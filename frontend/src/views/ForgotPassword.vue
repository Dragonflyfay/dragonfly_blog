<script setup>
import { ref, reactive, computed } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Message, Lock, Key } from '@element-plus/icons-vue'
import { sendResetCodeService, resetPasswordByEmailService } from '@/api/user.js'

const router = useRouter()

// 表单数据
const form = reactive({
  email: '',
  code: '',
  newPassword: '',
  confirmPassword: '',
})

// 表单引用
const formRef = ref()

// 发送验证码状态
const sending = ref(false)
const countdown = ref(0)
let timer = null

// 提交状态
const submitting = ref(false)

// 计算按钮文案
const sendBtnText = computed(() => {
  if (countdown.value > 0) return `${countdown.value} 秒后重发`
  return sending.value ? '发送中...' : '获取验证码'
})

// 校验规则
const rules = {
  email: [
    { required: true, message: '请输入邮箱', trigger: 'blur' },
    { type: 'email', message: '邮箱格式不正确', trigger: 'blur' },
  ],
  code: [
    { required: true, message: '请输入验证码', trigger: 'blur' },
    { pattern: /^\d{6}$/, message: '验证码是 6 位数字', trigger: 'blur' },
  ],
  newPassword: [
    { required: true, message: '请输入新密码', trigger: 'blur' },
    { min: 5, max: 16, message: '密码长度为 5-16 位', trigger: 'blur' },
  ],
  confirmPassword: [
    { required: true, message: '请再次输入新密码', trigger: 'blur' },
    {
      validator: (rule, value, callback) => {
        if (value !== form.newPassword) {
          callback(new Error('两次输入的密码不一致'))
        } else {
          callback()
        }
      },
      trigger: 'blur',
    },
  ],
}

// 发送验证码
const sendCode = async () => {
  // 单独校验邮箱
  try {
    await formRef.value.validateField('email')
  } catch {
    return
  }

  sending.value = true
  try {
    await sendResetCodeService(form.email)
    ElMessage.success('验证码已发送，请查收邮箱')
    // 启动 60 秒倒计时
    countdown.value = 60
    timer = setInterval(() => {
      countdown.value--
      if (countdown.value <= 0) {
        clearInterval(timer)
        timer = null
      }
    }, 1000)
  } catch (e) {
    // 错误已在 request 拦截器统一提示
  } finally {
    sending.value = false
  }
}

// 提交重置
const submit = async () => {
  try {
    await formRef.value.validate()
  } catch {
    return
  }

  submitting.value = true
  try {
    await resetPasswordByEmailService({
      email: form.email,
      code: form.code,
      newPassword: form.newPassword,
      confirmPassword: form.confirmPassword,
    })
    ElMessage.success('密码重置成功，请用新密码登录')
    setTimeout(() => router.push('/login'), 800)
  } catch (e) {
    // 错误已在 request 拦截器统一提示
  } finally {
    submitting.value = false
  }
}

// 组件销毁时清理定时器
import { onBeforeUnmount } from 'vue'
onBeforeUnmount(() => {
  if (timer) {
    clearInterval(timer)
    timer = null
  }
})
</script>

<template>
  <div class="forgot-container">
    <div class="forgot-card">
      <!-- 左侧装饰 -->
      <div class="decorative-area">
        <div class="logo-wrapper">
          <img src="@/assets/logo.png" alt="logo" class="logo" />
          <span class="logo-text">dragonfly 笔记</span>
        </div>
        <div class="slogan">
          <p>找回密码</p>
          <p>重新出发</p>
        </div>
        <div class="floating-emoji">🔐</div>
        <div class="floating-emoji">📧</div>
        <div class="floating-emoji">✨</div>
      </div>

      <!-- 右侧表单 -->
      <div class="form-area">
        <el-form ref="formRef" :model="form" :rules="rules" size="large" class="forgot-form">
          <div class="form-header">
            <h1 class="form-title">找回密码</h1>
            <p class="form-subtitle">输入注册邮箱，我们会发送验证码</p>
          </div>

          <el-form-item prop="email">
            <el-input
              v-model="form.email"
              :prefix-icon="Message"
              placeholder="请输入注册时的邮箱"
              class="custom-input"
            />
          </el-form-item>

          <el-form-item prop="code">
            <div class="code-row">
              <el-input
                v-model="form.code"
                :prefix-icon="Key"
                placeholder="6 位验证码"
                maxlength="6"
                class="custom-input code-input"
              />
              <el-button
                class="send-btn"
                :disabled="countdown > 0 || sending"
                :loading="sending"
                @click="sendCode"
              >
                {{ sendBtnText }}
              </el-button>
            </div>
          </el-form-item>

          <el-form-item prop="newPassword">
            <el-input
              v-model="form.newPassword"
              :prefix-icon="Lock"
              type="password"
              placeholder="请输入新密码（5-16 位）"
              show-password
              class="custom-input"
            />
          </el-form-item>

          <el-form-item prop="confirmPassword">
            <el-input
              v-model="form.confirmPassword"
              :prefix-icon="Lock"
              type="password"
              placeholder="请再次输入新密码"
              show-password
              class="custom-input"
            />
          </el-form-item>

          <el-form-item>
            <el-button
              class="submit-btn"
              type="primary"
              size="large"
              :loading="submitting"
              @click="submit"
            >
              重置密码
            </el-button>
          </el-form-item>

          <div class="form-footer">
            <span>想起密码了？</span>
            <el-link
              type="primary"
              underline="hover"
              @click="router.push('/login')"
              class="switch-link"
            >
              返回登录 →
            </el-link>
          </div>
        </el-form>
      </div>
    </div>
  </div>
</template>

<style lang="scss" scoped>
.forgot-container {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(145deg, #f5f0ff 0%, #e8ddf8 50%, #fce4ec 100%);
  padding: 20px;
}

.forgot-card {
  width: 1000px;
  max-width: 95%;
  min-height: 600px;
  background: rgba(255, 255, 255, 0.96);
  border-radius: 40px;
  display: flex;
  overflow: hidden;
  box-shadow: 0 30px 50px rgba(0, 0, 0, 0.08);
}

.decorative-area {
  flex: 1;
  background: linear-gradient(135deg, #f8b4d9 0%, #c5a3ff 50%, #a8e6cf 100%);
  padding: 48px 32px;
  display: flex;
  flex-direction: column;
  position: relative;
  overflow: hidden;
}

.logo-wrapper {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 60px;
  z-index: 2;
}

.logo {
  width: 48px;
  height: 48px;
  filter: drop-shadow(0 4px 8px rgba(0, 0, 0, 0.08));
}

.logo-text {
  font-size: 24px;
  font-weight: 700;
  color: white;
  letter-spacing: 2px;
  text-shadow: 0 2px 4px rgba(0, 0, 0, 0.08);
  background: rgba(255, 255, 255, 0.2);
  padding: 4px 12px;
  border-radius: 40px;
  backdrop-filter: blur(4px);
}

.slogan {
  margin-top: auto;
  margin-bottom: 60px;
  z-index: 2;

  p {
    font-size: 28px;
    font-weight: 600;
    color: white;
    margin: 8px 0;
    line-height: 1.3;
    text-shadow: 0 2px 4px rgba(0, 0, 0, 0.08);
    background: rgba(255, 255, 255, 0.15);
    display: inline-block;
    padding: 4px 16px;
    border-radius: 60px;
    backdrop-filter: blur(4px);
  }
}

.floating-emoji {
  position: absolute;
  font-size: 28px;
  opacity: 0.35;
  animation: float 6s infinite ease-in-out;

  &:nth-child(3) {
    top: 15%;
    left: 10%;
    animation-delay: 0s;
  }
  &:nth-child(4) {
    bottom: 20%;
    right: 12%;
    animation-delay: 1s;
    font-size: 36px;
  }
  &:nth-child(5) {
    top: 55%;
    left: 15%;
    animation-delay: 2s;
    font-size: 32px;
  }
}

@keyframes float {
  0%,
  100% {
    transform: translateY(0) rotate(0deg);
  }
  50% {
    transform: translateY(-15px) rotate(5deg);
  }
}

.form-area {
  flex: 1;
  padding: 48px 40px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(145deg, #ffffff 0%, #fef9ff 100%);
}

.forgot-form {
  width: 100%;
  max-width: 340px;
}

.form-header {
  text-align: center;
  margin-bottom: 32px;
}

.form-title {
  font-size: 28px;
  font-weight: 700;
  margin-bottom: 8px;
  background: linear-gradient(135deg, #c5a3ff, #f8b4d9, #a8e6cf);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
}

.form-subtitle {
  font-size: 13px;
  color: #b0a7c0;
}

.custom-input {
  :deep(.el-input__wrapper) {
    border-radius: 48px;
    padding: 8px 20px;
    background-color: #faf7ff;
    border: 1px solid #f0e5ff;
    transition: all 0.3s ease;
    box-shadow: none;

    &:hover {
      border-color: #d9b8ff;
      background-color: #fff;
    }
    &.is-focus {
      border-color: #c5a3ff;
      background-color: #fff;
      box-shadow: 0 0 0 4px rgba(197, 163, 255, 0.12);
    }
  }

  :deep(.el-input__prefix) {
    margin-right: 12px;
    color: #c5a3ff;
  }
}

.code-row {
  display: flex;
  gap: 12px;
  width: 100%;

  .code-input {
    flex: 1;
  }

  .send-btn {
    border-radius: 48px;
    padding: 10px 18px;
    font-size: 13px;
    font-weight: 500;
    background: linear-gradient(135deg, #c5a3ff, #f8b4d9);
    color: #fff;
    border: none;
    white-space: nowrap;
    transition: all 0.3s ease;

    &:hover:not(:disabled) {
      transform: translateY(-2px);
      box-shadow: 0 6px 16px rgba(197, 163, 255, 0.4);
    }

    &:disabled {
      opacity: 0.6;
      cursor: not-allowed;
    }
  }
}

.submit-btn {
  width: 100%;
  background: linear-gradient(135deg, #c5a3ff 0%, #f8b4d9 100%);
  border: none;
  border-radius: 48px;
  padding: 14px;
  font-size: 16px;
  font-weight: 500;
  color: white;
  transition: all 0.3s ease;

  &:hover {
    transform: translateY(-2px);
    box-shadow: 0 8px 20px rgba(197, 163, 255, 0.4);
  }
}

.form-footer {
  text-align: center;
  margin-top: 24px;
  font-size: 13px;
  color: #b0a7c0;

  .switch-link {
    margin-left: 8px;
    font-weight: 500;
    color: #c5a3ff;
  }
}
</style>
