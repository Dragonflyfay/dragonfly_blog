# Dragonfly 笔记

一个前后端分离的图文 / 视频笔记分享平台（"小红书"风格）。后端是 Spring Boot 3 单体应用，前端是 Vue 3 单页应用，覆盖用户侧发现、发布、消息、个人中心与完整的管理后台。

## 功能概览

| 模块 | 能力 |
| --- | --- |
| 用户与认证 | 注册登录、JWT + Redis 白名单鉴权、BCrypt 密码（兼容旧 MD5 自动升级）、邮箱验证码找回密码 |
| 笔记 | 图文 / 视频、草稿 / 已发布、话题联动、级联删除、Elasticsearch 同步 |
| 话题 | 增删改查、Redis 列表缓存、删除前校验 |
| 评论 | 多级嵌套评论树、逻辑删除、评论计数 |
| 点赞 / 收藏 | Redis 状态与计数、MySQL 记录、定时回写、批量状态查询 |
| 关注 | 关注 / 取关、粉丝与关注列表、计数增减 |
| 通知 | 点赞 / 评论 / 关注个人通知、管理员系统通知与广播（按 `batch_id` 扇出）、草稿过滤 |
| 搜索 | Elasticsearch + IK 分词、关键词高亮、MySQL 实时计数覆盖、ES 故障回退 LIKE |
| 浏览统计 | 1 小时去重、去重浏览人数统计 |
| 管理后台 | 仪表盘、话题 / 笔记 / 评论 / 用户角色 / 系统通知 / 操作日志 |
| 文件上传 | 阿里云 OSS，图片 ≤ 10MB、视频 ≤ 500MB |

## 技术栈

**后端**

- Java 17 · Spring Boot 3.1.3
- MyBatis-Plus 3.5.3（注解 SQL 为主）
- MySQL 8 · Redis 7 · Elasticsearch 8 + IK
- JWT（java-jwt）、Spring Security Crypto（BCrypt）
- 阿里云 OSS SDK、Spring Mail
- 统一返回 `Result<T>` / 分页 `PageBean<T>`

**前端**

- Vue 3 · Vite · Pinia · vue-router 4 · axios
- Element Plus · ECharts · wangEditor / Quill
- Node `^20.19.0 || >=22.12.0`

**基础设施**（`docker-compose.yml`）

MySQL（宿主 3307）、Redis（6379）、Elasticsearch（9200）、Kibana（5601）、Zookeeper（2181）、Kafka（9092）、Kafka UI（8082）。

## 项目结构

```
dragonfly_blog/
├── src/main/java/com/dragonfly/    # 后端源码
│   ├── controller/                 # REST 接口层
│   ├── service/ + impl/            # 业务层
│   ├── mapper/                     # MyBatis-Plus Mapper
│   ├── pojo/ vo/ anno/ enums/      # 实体、返回体、注解
│   ├── interceptors/               # 登录 / 角色拦截器
│   ├── config/ task/ utils/        # 配置、定时任务、工具类
│   └── exception/                  # 全局异常处理
├── src/main/resources/db/          # 增量脚本与开发种子数据
├── frontend/                       # Vue 3 前端
│   └── src/{api,views,layouts,router,stores,utils}
├── documents/                      # 项目开发规划与子功能规划
├── init.sql                        # 13 张表完整 DDL
├── docker-compose.yml              # 基础设施编排
└── .env.example                    # 环境变量模板
```

## 快速开始

### 1. 配置环境变量

复制 `.env.example` 为 `.env` 并填写：

```bash
MYSQL_ROOT_PASSWORD=你的MySQL密码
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

MySQL 首次启动会自动执行 `init.sql` 建表（库名 `dragonfly_blog`，宿主端口 `3307`）。需要开发数据时，手动执行 `src/main/resources/db/seed_dev_data.sql`。

### 3. 启动后端

```bash
mvn spring-boot:run          # 端口 :8080
```

### 4. 启动前端

```bash
cd frontend
npm install
npm run dev                  # Vite 开发服务器，/api 代理到 localhost:8080
```

浏览器访问 Vite 输出的地址即可。生产构建：`npm run build`（输出到 `frontend/dist`）。

## 常用命令

```bash
# 后端
mvn test                                   # 运行测试
mvn -Dtest=ClassName test                  # 单个测试类
mvn clean package                          # 构建可执行 jar

# 前端
cd frontend
npm run build                              # 生产构建
npm run format                             # prettier 格式化 src/
```

## 关键约定

- **鉴权**：登录签发 JWT 并写入 Redis（TTL 12 小时），`LoginInterceptor` 校验 `Authorization` 头；`/admin/**` 额外经过 `RoleInterceptor`。
- **角色**：`user` / `admin` / `super_admin`，比较时忽略大小写。
- **笔记状态**：`已发布` / `草稿`（中文字符串字面量，逻辑依赖精确匹配）。
- **分页**：Mapper 手写 `LIMIT offset, pageSize`，`offset = (pageNum - 1) * pageSize`。
- **包装返回**：`code=0` 成功，`code=1` 失败。

## API 一览

所有接口以 `/api` 为前端前缀，由 Vite 代理去掉后转发到后端。详细清单见 [项目开发规划 · 第 5 章](documents/项目开发规划.md)。

- `/user` 用户与账号
- `/note` 笔记
- `/topic` 话题
- `/comment` 评论
- `/like` 点赞
- `/favorite` 收藏
- `/follow` 关注
- `/view` 浏览
- `/notification` 通知
- `/search` 全文搜索
- `/admin` 管理后台
- `/upload` 文件上传

## 项目状态

功能开发已完成，当前处于工程收口阶段：P0 基线修复完成，P1 稳定性修复进行中，自动化测试与 CI、Docker 部署闭环尚未建立。详细的当前脉络、已知问题与里程碑规划见 [项目开发规划 · 第 13 章](documents/项目开发规划.md)。

子功能规划位于 `documents/part/`，按模块拆分。

## 许可证

未指定。
