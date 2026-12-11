# Dragonfly 笔记

前后端分离的图文 / 视频笔记分享平台（"小红书"风格）。后端为 Spring Boot 3 单体应用，前端为 Vue 3 单页应用，包含用户侧社区功能与完整的管理后台。

- 用户侧：发现、发布、消息、我的
- 管理侧：仪表盘、内容管理、用户角色、系统通知、操作日志

## 目录

- [功能特性](#功能特性)
- [技术栈](#技术栈)
- [系统架构](#系统架构)
- [目录结构](#目录结构)
- [快速开始](#快速开始)
- [配置说明](#配置说明)
- [数据库设计](#数据库设计)
- [API 概览](#api-概览)
- [定时任务与缓存键](#定时任务与缓存键)
- [常见问题排查](#常见问题排查)
- [项目状态与规划](#项目状态与规划)
- [相关文档](#相关文档)

## 功能特性

| 模块 | 能力 | 关键实现 |
| --- | --- | --- |
| 用户与认证 | 注册、登录、资料修改、头像、修改密码 | JWT + Redis 白名单；BCrypt，兼容存量 MD5 并在登录时自动升级 |
| 找回密码 | 邮箱验证码重置 | Redis 60 秒限频、验证码 5 分钟有效、错误 5 次锁定 10 分钟 |
| 笔记 | 图文 / 视频、草稿 / 已发布、分页、详情 | 话题计数联动、ES 同步、删除级联清理 |
| 话题 | 增删改查 | Redis 列表缓存 1 小时；存在已发布笔记时禁止删除 |
| 评论 | 多级嵌套评论树、回复 | 逻辑删除（`status=0`）、评论计数原子增减、触发通知 |
| 点赞 | 笔记 / 评论点赞、批量状态查询 | Redis 状态与计数 + MySQL 记录 + 定时回写 |
| 收藏 | 笔记收藏、批量状态查询 | 唯一索引防重复收藏 |
| 关注 | 关注 / 取关、粉丝与关注列表 | 计数增减，取关用 `GREATEST(x-1,0)` 防负 |
| 通知 | 点赞 / 评论 / 关注个人通知 | 系统通知（type 5）支持广播，按 `batch_id` 扇出，草稿仅管理员可见 |
| 全文搜索 | 中文分词、关键词高亮、分页 | Elasticsearch + IK；MySQL 实时计数覆盖；ES 不可用时回退 SQL LIKE |
| 浏览统计 | 浏览记录、去重浏览人数 | 同一用户 1 小时内不重复计数，`COUNT(DISTINCT user_id)` |
| 管理后台 | 仪表盘、话题 / 笔记 / 评论 / 用户角色 / 系统通知 / 操作日志 | ECharts 图表、角色拦截 |
| 文件上传 | 图片 / 视频上传到阿里云 OSS | 图片 ≤ 10MB、视频 ≤ 500MB |

## 技术栈

### 后端

| 类别 | 选型 | 版本 |
| --- | --- | --- |
| 语言 / 运行时 | Java | 17 |
| 框架 | Spring Boot | 3.1.3 |
| ORM | MyBatis-Plus | 3.5.3（注解 SQL 为主，`NoteMapper.xml` 为辅） |
| 数据库 | MySQL | 8.0.33 |
| 缓存 | Redis | 7.2 |
| 搜索 | Elasticsearch + IK 分词 | 8.11.0 |
| 认证 | java-jwt | 4.4.0（HMAC256） |
| 密码 | spring-security-crypto | BCrypt |
| 对象存储 | 阿里云 OSS SDK | 3.18.4 |
| 邮件 | spring-boot-starter-mail | QQ SMTP |
| 参数校验 | spring-boot-starter-validation | — |
| 环境变量 | spring-dotenv | 4.0.0 |

`pom.xml` 中还声明了 PageHelper、Kafka、RocketMQ、WebSocket、LangChain4j，当前均未在业务中使用（分页为手写 `LIMIT offset, pageSize`）。

### 前端

Vue 3.5 · Vite 8 · Element Plus 2.13 · Pinia 3 · vue-router 4 · axios 1.x · ECharts 6 · wangEditor / Quill。

要求 Node 版本 `^20.19.0 || >=22.12.0`。

### 基础设施（`docker-compose.yml`）

| 服务 | 容器名 | 宿主端口 | 说明 |
| --- | --- | --- | --- |
| MySQL | dragonfly-mysql | 3307 → 3306 | 库名 `dragonfly_blog`，utf8mb4，首次启动执行 `init.sql` |
| Redis | dragonfly-redis | 6379 | 必须提供 `REDIS_PASSWORD`，否则 compose 拒绝启动 |
| Elasticsearch | dragonfly-elasticsearch | 9200 / 9300 | 单节点、关闭安全，挂载 IK 插件 |
| Kibana | dragonfly-kibana | 5601 | ES 可视化 |
| Zookeeper | dragonfly-zookeeper | 2181 | Kafka 依赖 |
| Kafka | dragonfly-kafka | 9092 | 双 listener（宿主 9092 / 容器内 29092） |
| Kafka UI | dragonfly-kafka-ui | 8082 | 与后端 8080 不冲突 |

## 系统架构

### 请求链路

```
浏览器（Vue 3 SPA）
   │  axios baseURL = /api
   ▼
Vite Dev Server  ── 代理 /api → localhost:8080，并去掉 /api 前缀
   ▼
Spring Boot :8080
   ├─ LoginInterceptor   校验 Authorization 头，token 必须存在于 Redis（TTL 12h）
   ├─ RoleInterceptor    仅 /admin/**，按方法上的 @RequireRole 校验角色
   ├─ Controller → Service → Mapper
   ▼
MySQL（业务主库） / Redis（登录态、点赞状态与计数、话题缓存、验证码） / Elasticsearch（note 索引） / 阿里云 OSS（媒体）
```

### 后端分层

```
src/main/java/com/dragonfly/
├── anno/            自定义注解（@RequireRole、@LogOperation）
├── aspect/          OperationLogAspect（操作日志切面）
├── config/          ElasticsearchConfig、RedisConfig、WebConfig
├── controller/      15 个 REST Controller
├── document/        NoteDocument（ES 索引映射）
├── enums/           NotificationType
├── exception/       GlobalExceptionHandle
├── interceptors/    LoginInterceptor、RoleInterceptor
├── mapper/          MyBatis-Plus Mapper（注解 SQL）
├── pojo/            实体 + Result / PageBean
├── service/ + impl/ 业务层
├── task/            LikeCountSyncTask（点赞数回写）
├── utils/           JwtUtil、RedisCache、PasswordUtils、EmailUtils、AliOssUtil、ThreadLocalUtil
└── vo/              管理端统计 VO
```

### 鉴权流程

1. `POST /user/login` 校验密码（BCrypt，旧 MD5 校验通过后自动升级）。
2. 签发 JWT（claims：`id`、`username`、`role`），token 以自身为 key 写入 Redis，TTL 12 小时。
3. 后续请求携带 `Authorization`，`LoginInterceptor` 比对 Redis 并解析 claims 到 `ThreadLocalUtil`，失败返回 401。
4. 白名单（无需登录）：`/user/login`、`/user/register`、`/user/password/send-code`、`/user/password/reset`。
5. `/admin/**` 额外经过 `RoleInterceptor`，角色 `user` / `admin` / `super_admin` 比较时忽略大小写，`super_admin` 默认放行。
6. 修改密码后删除 Redis 中的当前 token，强制重新登录。

### 点赞计数模型

- Redis key：`like:note:{noteId}:{userId}`、`like:comment:{commentId}:{userId}`（状态，7 天过期，空值缓存 5 分钟防穿透）。
- 计数 key：`like:count:note:{id}`、`like:count:comment:{id}`；待回写集合：`sync:note:ids`、`sync:comment:ids`。
- 写路径：Redis 去重 → 状态置位 → 计数自增 / 自减 → 写 / 删 `like_record` → 同步更新 MySQL 计数 → 更新 ES `likesCount` → 发送通知。
- `LikeCountSyncTask` 每 5 分钟把集合内 ID 的计数回写 MySQL，每日 03:00 全量兜底。

### 搜索流程

- 索引 `note`：`title` / `content` 使用 `ik_max_word`，`state` / `noteCategory` / `coverImg` 为 keyword。
- 查询：关键词 multiMatch（`title^3` + `content`）+ `state=已发布` + 可选 `topicId`，按 `createTime` 倒序。
- 结果用 MySQL 的实时 `likesCount/commentsCount/favoritesCount/viewsCount` 覆盖 ES 值，避免近实时延迟导致计数回退。
- 管理员可通过 `POST /search/rebuild` 全量重建索引。

### 系统通知广播

- 指定用户：插入一行通知。
- 广播（`userId` 为空或 0）：先插入 `user_id=0`、`is_read=1` 的母版，以其 ID 作为 `batchId`，为除当前管理员外的每个用户插入一行，最后回填母版 `batch_id`。
- 编辑 / 删除广播按 `batch_id` 操作整组；`status=draft` 的通知对普通用户不可见。

## 目录结构

```
dragonfly_blog/
├── src/main/java/com/dragonfly/    # 后端源码
├── src/main/resources/
│   ├── application.yml             # 公共配置（激活 dev，端口 8080）
│   ├── application-dev.yml         # 本地开发（MySQL 3307、打印 SQL）
│   ├── application-prod.yml        # 生产（全部走环境变量）
│   ├── com/dragonfly/mapper/       # NoteMapper.xml
│   └── db/                         # 增量 SQL 与开发种子数据
├── src/test/java/                  # 测试
├── frontend/                       # Vue 3 前端
│   └── src/{api,views,layouts,router,stores,utils}
├── documents/                      # 项目开发规划与子功能规划
├── docker/elasticsearch/plugins/ik # IK 分词插件
├── init.sql                        # 13 张表完整 DDL
├── docker-compose.yml              # 基础设施编排
├── .env.example                    # 环境变量模板
└── pom.xml
```

前端路由：

- 用户侧：`/home`（发现）、`/publish`、`/notification`、`/me`、`/user/info|avatar|resetPassword`
- 管理侧：`/admin/home`、`/admin/topic`、`/admin/note`、`/admin/comment`、`/admin/userRole`、`/admin/adminRole`、`/admin/notification`、`/admin/logs`、`/admin/user/*`

## 快速开始

### 前置要求

- Java 17、Maven 3.8+
- Node `^20.19.0 || >=22.12.0`
- Docker Desktop（用于 MySQL / Redis / ES 等基础设施）
- 阿里云 OSS 账号（上传功能必需，不配则上传接口不可用）
- QQ 邮箱 SMTP 授权码（找回密码功能必需）

### 1. 配置环境变量

复制模板并填写：

```bash
cp .env.example .env
```

```bash
MYSQL_ROOT_PASSWORD=你的MySQL密码
MYSQL_PASSWORD=你的MySQL密码
REDIS_PASSWORD=你的Redis密码
JWT_SECRET=你的JWT密钥（建议32位以上随机字符串）
OSS_ACCESS_KEY_ID=你的AccessKeyId
OSS_ACCESS_KEY_SECRET=你的AccessKeySecret
OSS_ENDPOINT=https://oss-cn-beijing.aliyuncs.com
OSS_BUCKET_NAME=dragonfly-blog
OSS_REGION=cn-beijing
MAIL_USERNAME=your_qq_mail_address
MAIL_AUTH_CODE=your_qq_mail_auth_code
```

`.env` 已被 `.gitignore` 忽略，不要提交真实密钥。

### 2. 启动基础设施

```bash
docker compose up -d
```

- MySQL 映射到宿主 `3307`，首次启动自动执行 `init.sql` 建 13 张表。
- 需要开发数据时手动执行 `src/main/resources/db/seed_dev_data.sql`。
- ES 的 IK 插件来自 `docker/elasticsearch/plugins/ik`，无需额外安装。

### 3. 启动后端

```bash
mvn spring-boot:run
```

默认端口 `8080`，默认 profile `dev`。

### 4. 启动前端

```bash
cd frontend
npm install
npm run dev
```

Vite 将 `/api` 代理到 `http://localhost:8080` 并去掉前缀，后端路由本身不带 `/api`。

访问 Vite 输出的地址即可。生产构建：

```bash
npm run build      # 输出到 frontend/dist
```

### 已有数据库升级

存量库需要补 `comment`、`notification` 的 `update_time` 列：

```bash
mysql -h 127.0.0.1 -P 3307 -uroot -p dragonfly_blog \
  < src/main/resources/db/20261204_fix_update_time.sql
```

其他增量脚本（通知表、收藏表等）位于 `src/main/resources/db/`。

### 常用命令

```bash
# 后端
mvn test                                   # 运行全部测试
mvn -Dtest=ClassName test                  # 单个测试类
mvn -Dtest=ClassName#method test           # 单个测试方法
mvn clean package                          # 构建可执行 jar

# 前端
cd frontend
npm run build                              # 生产构建
npm run format                             # prettier 格式化 src/
```

## 配置说明

### 配置分层

| 文件 | 作用 |
| --- | --- |
| `application.yml` | 公共配置：默认 `dev`、上传上限 500MB、QQ SMTP、端口 8080、JWT 过期 12h、驼峰映射 |
| `application-dev.yml` | 本地 MySQL `localhost:3307`、Redis、ES、Kafka；打印 SQL；JWT 有开发默认值 |
| `application-prod.yml` | 全部走环境变量；连接池 100；关闭 SQL 日志；日志写 `/var/log/dragonfly/app.log` |

### 环境变量

| 变量 | 用途 |
| --- | --- |
| `MYSQL_PASSWORD` | 开发库密码（用户名固定 `root`） |
| `REDIS_PASSWORD` | Redis 密码，compose 强制要求 |
| `JWT_SECRET` | JWT 签名密钥，生产必填 |
| `MAIL_USERNAME` / `MAIL_AUTH_CODE` | 发件邮箱与 SMTP 授权码 |
| `OSS_ACCESS_KEY_ID` / `OSS_ACCESS_KEY_SECRET` | 阿里云 OSS 凭证 |
| `OSS_ENDPOINT` / `OSS_BUCKET_NAME` / `OSS_REGION` | OSS 端点、Bucket、地域 |
| `DB_HOST` / `DB_PORT` / `DB_NAME` / `DB_USER` / `DB_PASSWORD` | 生产数据库（`application-prod.yml`） |
| `REDIS_HOST` / `REDIS_PORT` / `REDIS_PASSWORD` | 生产 Redis |
| `ES_HOST` | 生产 Elasticsearch |

OSS 配置细节见 [OSS_ENV_CONFIG.md](OSS_ENV_CONFIG.md)。

## 数据库设计

库名 `dragonfly_blog`，完整 DDL 见 [init.sql](init.sql)。

| 表 | 说明 | 关键字段 |
| --- | --- | --- |
| `user` | 用户 | username, password, nickname, email, user_pic, role, followers_count, following_count, status |
| `note` | 笔记 | title, content, note_category(image/video), images(JSON), video, topic_id, cover_img, state(已发布/草稿), views/likes/comments/favorites_count, create_user, publish_time |
| `topic` | 话题 | topic_name, notes_count, description |
| `comment` | 评论 | note_id, user_id, parent_id(0 为根), reply_to_user_id, content, likes_count, status |
| `follow` | 关注关系 | follower_id, following_id, status |
| `like_record` | 点赞记录 | user_id, target_type(1 笔记/2 评论), target_id |
| `favorite_record` | 收藏记录 | user_id, target_type, target_id |
| `notification` | 通知 | user_id, from_user_id, type(1–5), target_type/target_id, title, content, priority, status(draft/published), batch_id, is_read |
| `note_view` | 浏览记录 | note_id, user_id, view_time, ip, user_agent |
| `operation_log` | 操作日志 | operator, module, action, detail, ip |
| `tag` / `note_tag` / `sys_config` | 预留表 | 当前无业务代码使用 |

关系：

- `note.create_user` → `user.id`；`note.topic_id` → `topic.id`
- `comment.note_id` → `note.id`；`comment.user_id` / `reply_to_user_id` → `user.id`；`parent_id` 自关联
- `like_record` / `favorite_record` 通过 `target_type + target_id` 多态关联 `note` / `comment`
- `notification.user_id` / `from_user_id` → `user.id`，广播行通过 `batch_id` 归组

## API 概览

统一返回 `Result<T>`：`code=0` 成功、`code=1` 失败，含 `message`、`data`。分页返回 `PageBean<T>`：`total` + `items`。

鉴权说明：`公开` = 拦截器白名单；`登录` = 需有效 token；`登录（无角色校验）` = 在 `/admin/**` 下但当前无 `@RequireRole` 校验。

### 用户与账号

| 方法 | 路径 | 鉴权 | 说明 |
| --- | --- | --- | --- |
| POST | `/user/register` | 公开 | 注册，BCrypt 入库 |
| POST | `/user/login` | 公开 | 登录，返回 JWT |
| GET | `/user/userInfo` | 登录 | 当前用户信息 |
| PUT | `/user/update` | 登录 | 更新资料 |
| PUT | `/user/updateAvatar` | 登录 | 更新头像 |
| PATCH | `/user/updatePwd` | 登录 | 修改密码，成功后当前 token 失效 |
| GET | `/user/list` | 登录 | 用户列表 |
| PUT | `/user/updateRole` | 登录 | 修改角色 |
| POST | `/user/password/send-code` | 公开 | 发送找回密码验证码 |
| POST | `/user/password/reset` | 公开 | 重置密码 |
| POST | `/upload` | 公开 | 上传文件到 OSS |

### 笔记与话题

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| POST | `/note` | 新增笔记 |
| GET | `/note` | 当前用户笔记列表 |
| GET | `/note/detail?id=` | 笔记详情 |
| PUT | `/note` | 更新笔记 |
| DELETE | `/note?id=` | 删除（作者或管理员） |
| GET | `/note/page` | 分页查询 |
| GET | `/note/user/page` | 发现页分页（仅已发布） |
| GET | `/note/byIds?ids=` | 批量查询 |
| POST / GET / PUT / DELETE | `/topic`、`/topic/detail?id=` | 话题管理 |

### 互动

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| POST / PUT / DELETE | `/comment`、`/comment/{id}` | 新增 / 修改 / 逻辑删除评论 |
| GET | `/comment/note/{noteId}` | 构建多级评论树 |
| GET | `/comment/page` | 管理端评论分页 |
| POST / DELETE | `/like/note/{noteId}`、`/like/comment/{commentId}` | 点赞 / 取消 |
| GET | `/like/note/{noteId}/check` | 是否已点赞 |
| POST | `/like/note/batch-check` | 批量点赞状态 |
| POST / DELETE | `/favorite/note/{noteId}` | 收藏 / 取消收藏 |
| POST | `/favorite/notes/batch-check` | 批量收藏状态 |
| POST / DELETE | `/follow/{userId}` | 关注 / 取关 |
| GET | `/follow/{userId}/followers`、`/following` | 粉丝 / 关注列表 |
| POST | `/view/note/{noteId}` | 记录浏览（1 小时去重） |
| GET | `/view/note/{noteId}/count` | 去重浏览人数 |

### 通知与搜索

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/notification/list` | 通知分页 |
| GET | `/notification/unread/count` | 未读数 |
| GET | `/notification/unread/recent` | 最近 5 条未读 |
| PUT | `/notification/read/{id}`、`/read/all` | 标记已读 |
| DELETE | `/notification/{id}`、`/read/all` | 删除通知 |
| GET | `/search/simple?keyword=` | 简单搜索 |
| GET | `/search/notes` | 分页搜索（仅已发布） |
| GET | `/search/notes/highlight` | 搜索结果高亮 |
| POST | `/search/rebuild` | 全量重建 ES 索引 |

### 管理后台

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/admin/dashboard/stats` | 汇总统计 |
| GET | `/admin/dashboard/weekly-trend` | 近 7 天趋势 |
| GET | `/admin/dashboard/topic-stats` | 话题笔记分布 |
| GET | `/admin/logs` | 操作日志分页 |
| GET / POST / PUT / DELETE | `/admin/notifications` | 系统通知管理 |
| PUT | `/admin/notifications/{id}/status` | 切换草稿 / 发布 |

完整接口清单、参数与鉴权细节见 [项目开发规划 · 第 5 章](documents/项目开发规划.md)。

## 定时任务与缓存键

| 类型 | 内容 | 说明 |
| --- | --- | --- |
| 定时任务 | `LikeCountSyncTask` | 每 5 分钟回写点赞计数，每日 03:00 全量兜底 |
| 缓存 | `topics:all` | 话题列表，TTL 1 小时，增删改后主动清除 |
| 缓存 | `like:*` | 点赞状态、计数与待同步集合 |
| 缓存 | `pwd:code:{email}` | 找回密码验证码，5 分钟有效 |
| 缓存 | `pwd:code:limit:{email}` | 发送限频，60 秒 |
| 缓存 | JWT token 本身 | 登录白名单，TTL 12 小时 |

## 常见问题排查

**前端 401 / 请求打不到后端**
确认后端端口为 `8080`，`frontend/vite.config.js` 的代理目标也是 `8080`；Kafka UI 使用 `8082`，不要与之冲突。

**连接数据库失败**
`docker-compose.yml` 把 MySQL 映射到宿主 `3307`，`application-dev.yml` 也必须是 `3307`；`MYSQL_PASSWORD` 需与 compose 中的 `MYSQL_ROOT_PASSWORD` 一致。

**compose 启动报 Redis 密码缺失**
Redis 容器强制 `REDIS_PASSWORD`，未在 `.env` 中提供时 compose 直接拒绝启动。

**编辑评论 / 系统通知报 `Unknown column 'update_time'`**
存量库缺少列，执行 `src/main/resources/db/20261204_fix_update_time.sql`；新库由 `init.sql` 直接创建。

**中文搜索不生效 / 排序异常**
确认 ES 容器已加载 `docker/elasticsearch/plugins/ik` 插件，索引由 `NoteDocument` 建立而非动态映射；必要时调用 `POST /search/rebuild`。

**上传失败**
检查 `.env` 中 OSS 四项配置；上传大小上限为图片 10MB、视频 500MB，Spring multipart 总上限 500MB。

**找回密码收不到邮件**
QQ 邮箱需要使用 SMTP 授权码（`MAIL_AUTH_CODE`），不是登录密码；端口 587 + STARTTLS。

**ES 未启动时能否使用**
可以。搜索服务在 ES 异常时回退到 MySQL `LIKE` 查询，但计数以 MySQL 实时值为准。

## 项目状态与规划

功能开发已完成（12 个子规划全部落地），当前处于工程收口阶段：

- P0 基线修复：10/10 完成（端口链路、DDL 漂移、笔记越权、后台角色校验、上传鉴权、密钥处理等）
- P1 稳定性：大部分完成，计数权威模型与事务后事件仍待收口
- 未建立：自动化测试与 CI、后端 / 前端 Dockerfile、Flyway 迁移、README 启动链路（本文档补齐启动部分）
- 已知问题：点赞 / 收藏计数多处口径未统一；通知与 ES 同步在事务内执行、失败仅记日志；前端存在超大单文件组件

后续里程碑（M1 基线固化 → M2 数据一致性 → M3 架构治理 → M4 前端重构 → M5 测试与 CI → M6 功能补齐）见 [项目开发规划 · 第 13 章](documents/项目开发规划.md)。新增功能（私聊与群聊、草稿箱、个人主页、关注流、标签、搜索历史等）处于规划阶段。

## 相关文档

| 文档 | 内容 |
| --- | --- |
| [项目开发规划](documents/项目开发规划.md) | 主规划：技术选型、架构、数据库、API、流程、里程碑 |
| [子功能规划](documents/part/) | 按模块拆分的开发细节 |
| [OSS 配置说明](OSS_ENV_CONFIG.md) | 阿里云 OSS 环境变量 |
| [CLAUDE.md](CLAUDE.md) | 面向协作工具的代码约定与架构速览 |

## 许可证

未指定。
