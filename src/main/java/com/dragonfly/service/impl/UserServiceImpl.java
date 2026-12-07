package com.dragonfly.service.impl;

import com.dragonfly.exception.BusinessException;
import com.dragonfly.mapper.UserMapper;
import com.dragonfly.pojo.User;
import com.dragonfly.service.UserService;
import com.dragonfly.utils.EmailUtils;
import com.dragonfly.utils.Md5Utils;
import com.dragonfly.utils.PasswordUtils;
import com.dragonfly.utils.ThreadLocalUtil;
import lombok.extern.slf4j.Slf4j;
import org.apache.ibatis.annotations.Update;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.Map;
import java.util.Random;
import java.util.concurrent.TimeUnit;

/**
 * 描述：
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/3/29 16:12
 */

@Service
public class UserServiceImpl implements UserService {
    //用Mapper层方法实现Sql查询
    @Autowired
    private UserMapper userMapper;
    @Autowired
    private EmailUtils emailUtils;

    @Autowired
    private StringRedisTemplate stringRedisTemplate;
    // Redis Key 前缀
    private static final String CODE_KEY_PREFIX = "pwd:code:";
    private static final String LIMIT_KEY_PREFIX = "pwd:code:limit:";
    private static final String FAIL_KEY_PREFIX = "pwd:code:fail:";
    private static final Logger log = LoggerFactory.getLogger(UserServiceImpl.class);
    @Override
    public User findByUserName(String username) {
        User u=userMapper.findByUserName(username);

        return u;
    }

    @Override
    public void register(String username, String password) {
        // BCrypt 加密（自带盐）
        String encoded = PasswordUtils.encode(password);
        userMapper.add(username, encoded);

    }

    @Override
    public void update(User user) {
        //更新  最近修改时间
        user.setUpdateTime(LocalDateTime.now());
        userMapper.update(user);

    }

    @Override
    public void updateAvatar(String avatarUrl) {
        Map<String,Object> map =ThreadLocalUtil.get();
        Integer id = (Integer)map.get("id");
        userMapper.updateAvatar(avatarUrl,id);
    }

    @Override
    public void updatePwd(String newPwd) {
        Map<String,Object> map =ThreadLocalUtil.get();
        Integer id = (Integer)map.get("id");
        userMapper.updatePwd(PasswordUtils.encode(newPwd), id);

    }

    @Override
    public void updateRole(Integer userId, String role) {
        userMapper.updateRole(userId,role);
    }

    @Override
    public void updatePwdById(Integer userId, String encodedPassword) {
        userMapper.updatePwd(encodedPassword, userId);
    }

    /**
     * 发送重置密码验证码
     */
    @Override
    public void sendResetCode(String email) {
        // 1. 校验邮箱是否已注册
        User user = userMapper.findByEmail(email);
        if (user == null) {
            // 安全考虑：不告诉攻击者邮箱是否存在，但用户体验会差
            throw new BusinessException("该邮箱未注册");
        }

        // 2. 60 秒内不能重复发送
        String limitKey = LIMIT_KEY_PREFIX + email;
        Boolean canSend = stringRedisTemplate.opsForValue()
                .setIfAbsent(limitKey, "1", 60, TimeUnit.SECONDS);
        if (Boolean.FALSE.equals(canSend)) {
            Long expire = stringRedisTemplate.getExpire(limitKey, TimeUnit.SECONDS);
            throw new BusinessException("发送过于频繁，请 " + expire + " 秒后重试");
        }

        // 3. 生成 6 位随机验证码
        String code = String.format("%06d", new Random().nextInt(1_000_000));

        // 4. 存 Redis，5 分钟过期
        String codeKey = CODE_KEY_PREFIX + email;
        stringRedisTemplate.opsForValue().set(codeKey, code, 5, TimeUnit.MINUTES);

        // 5. 发送邮件
        String html = buildResetCodeHtml(code);
        emailUtils.sendHtml(email, "【Dragonfly 笔记】重置密码验证码", html);

        log.info("📧 重置密码验证码已发送: email={}, code={}", email, code);
        // ⚠️ 生产环境不要打印 code，这里仅方便调试

        // 6. 清除失败次数
        stringRedisTemplate.delete(FAIL_KEY_PREFIX + email);
    }

    private String buildResetCodeHtml(String code) {
        return """
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; max-width: 500px; margin: 0 auto; padding: 30px; background: linear-gradient(135deg, #f5f0ff 0%%, #fce4ec 100%%); border-radius: 16px;">
            <div style="text-align: center; margin-bottom: 24px;">
                <h1 style="color: #6a4a9c; margin: 0 0 8px; font-size: 24px;">🐉 Dragonfly 笔记</h1>
                <p style="color: #a09abf; margin: 0; font-size: 14px;">重置密码验证码</p>
            </div>
            
            <div style="background: #fff; border-radius: 12px; padding: 32px; text-align: center; box-shadow: 0 4px 12px rgba(197, 163, 255, 0.1);">
                <p style="color: #4a4a6a; font-size: 14px; margin: 0 0 20px;">您正在申请重置密码，验证码为：</p>
                <div style="font-size: 36px; font-weight: bold; letter-spacing: 8px; color: #c5a3ff; padding: 16px; background: linear-gradient(135deg, #faf7ff, #f0e5ff); border-radius: 8px; margin: 0 0 20px;">
                    %s
                </div>
                <p style="color: #a09abf; font-size: 12px; margin: 0;">验证码 5 分钟内有效，请勿泄露给他人</p>
            </div>
            
            <div style="margin-top: 24px; padding: 16px; background: rgba(255, 255, 255, 0.5); border-radius: 8px;">
                <p style="color: #a09abf; font-size: 12px; margin: 0; line-height: 1.6;">
                    💡 如果这不是您的操作，请忽略此邮件，您的账号依然安全。
                </p>
            </div>
            
            <p style="text-align: center; color: #c5c0d4; font-size: 12px; margin: 24px 0 0;">
                © 2026 Dragonfly 笔记 · 记录每一次灵感
            </p>
        </div>
        """.formatted(code);

    }

    /**
     * 校验验证码并重置密码
     */
    @Override
    public void resetPasswordByEmail(String email, String code, String newPassword) {

        // 1. 校验失败次数（超过 5 次锁定 10 分钟）
        String failKey = FAIL_KEY_PREFIX + email;
        String failStr = stringRedisTemplate.opsForValue().get(failKey);
        int failCount = failStr == null ? 0 : Integer.parseInt(failStr);
        if (failCount >= 5) {
            throw new BusinessException("验证失败次数过多，请 10 分钟后再试");
        }

        // 2. 从 Redis 取验证码
        String codeKey = CODE_KEY_PREFIX + email;
        String savedCode = stringRedisTemplate.opsForValue().get(codeKey);
        if (savedCode == null) {
            throw new BusinessException("验证码已过期，请重新获取");
        }

        // 3. 比对
        if (!savedCode.equals(code)) {
            // 失败次数 +1，10 分钟过期
            Long newCount = stringRedisTemplate.opsForValue().increment(failKey);
            if (newCount != null && newCount == 1) {
                // 第一次失败时设置过期
                stringRedisTemplate.expire(failKey, 10, TimeUnit.MINUTES);
            }
            throw new BusinessException("验证码错误，还可尝试 " + (5 - failCount - 1) + " 次");
        }

        // 4. 校验用户
        User user = userMapper.findByEmail(email);
        if (user == null) {
            throw new BusinessException("用户不存在");
        }

        // 5. 更新密码（BCrypt）
        String encoded = PasswordUtils.encode(newPassword);
        userMapper.updatePwd(encoded, user.getId());

        // 6. 清理 Redis（验证码一次性使用）
        stringRedisTemplate.delete(codeKey);
        stringRedisTemplate.delete(failKey);

        log.info("✅ 用户 {} 通过邮箱重置密码成功", user.getId());
    }

    @Override
    public java.util.List<User> list() {
        return userMapper.list();
    }

    @Override
    public java.util.List<User> listBrief() {
        return userMapper.listBrief();
    }


}
