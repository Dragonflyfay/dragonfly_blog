# 12 文件上传与 OSS

> 制定时间：2026-11-17 12:00:10
> 状态：已完成（依据代码反向整理）
> 完成时间：2026-05-16 23:51:43（用 OSS 解决 H.265 视频转码问题）

## 1. 功能范围

- 图片上传（jpg/jpeg/png/gif/webp）
- 视频上传（mp4/mov/avi/flv/3gp）
- 上传后返回可访问 URL
- 视频依赖 OSS 工作流异步转码，接口直接返回转码后地址

## 2. 存储约定

- 服务：阿里云 OSS。
- Bucket：`dragonfly-blog`；Region：`cn-beijing`；Endpoint：`oss-cn-beijing.aliyuncs.com`。
- 路径：
  - 图片：`images/{UUID}.{ext}`
  - 原始视频：`video/raw/{UUID}.{ext}`
  - 转码后视频：`video/transcoded/{UUID}.mp4`
- 凭证：`AliOssUtil` 使用 `EnvironmentVariableCredentialsProvider`，环境变量见 `OSS_ENV_CONFIG.md`（`OSS_ACCESS_KEY_ID`、`OSS_ACCESS_KEY_SECRET` 等）。

## 3. 接口

| 方法 | 路径 | 鉴权 | 说明 |
| --- | --- | --- | --- |
| POST | `/upload` | 公开 | multipart 字段 `file`，返回 `Result<String>`（URL） |

`/upload` 在 `LoginInterceptor` 白名单中，未登录也可上传。

## 4. 关键流程

### 4.1 校验

1. 文件为空 → “上传文件不能为空”。
2. 原始文件名或 `Content-Type` 为空 → 拒绝。
3. `Content-Type` 必须在图片/视频白名单内。
4. 大小限制：图片 ≤ 10MB，视频 ≤ 500MB（Spring 全局上限 500MB）。
5. 扩展名取自原始文件名最后一个 `.` 之后并转小写。

### 4.2 图片

- 对象名 `images/{UUID}{ext}`，`AliOssUtil.uploadFile` 上传后返回 URL。

### 4.3 视频

1. 上传原始文件到 `video/raw/{UUID}{ext}`，触发 OSS 工作流转码。
2. 计算转码后对象名 `video/transcoded/{UUID}.mp4`。
3. 拼接公网 URL：`https://{bucket}.oss-{region}.aliyuncs.com/{objectName}`。
4. 立即返回转码后的 URL（工作流通常 1-2 分钟后可用）。
5. 原始/转码地址打印到标准输出。

## 5. 前端

- `views/user/Publish.vue`：图片通过 wangEditor 自定义上传或 `request.post('/upload')`；视频通过独立 axios 实例上传并显示进度；图片最多 9 张。
- `views/user/UserAvatar.vue`：先上传头像文件，再调用 `/user/updateAvatar` 保存 URL。
- 上传请求不携带业务 token 也可成功（后端白名单）。

## 6. 已知限制

- 上传接口公开，存在被滥用消耗 OSS 流量的风险（无登录、无频率限制、无文件内容校验）。
- 仅按客户端 `Content-Type` 判断类型，不校验文件头。
- 视频接口假设 OSS 工作流已配置；工作流未完成或失败时返回的 URL 暂不可访问，前端无轮询/重试机制。
- 扩展名替换使用 `fileName.replace(extension, ".mp4")`，若 UUID 中出现相同子串不会发生（扩展名含点），但属于脆弱写法。
- 残留 `System.out.println` 调试输出。
- 上传成功但业务保存失败时不会清理 OSS 文件，无垃圾回收。
