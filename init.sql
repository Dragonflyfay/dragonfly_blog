-- ============================================
-- Dragonfly Blog 数据库初始化脚本
-- 由 MySQL 官方镜像在首次启动时自动执行：
--   docker-compose.yml -> ./init.sql:/docker-entrypoint-initdb.d/init.sql
-- 仅在 mysql_data 卷为空时运行；重建需先 docker volume rm dragonfly_blog_mysql_data
--
-- 结构来源：现有 dragonfly_blog 库（13 张表），已剔除 AUTO_INCREMENT 计数与压测存储过程。
-- 本脚本只建表、不写入任何业务数据或账号凭据。
-- ============================================

CREATE DATABASE IF NOT EXISTS `dragonfly_blog`
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;
USE `dragonfly_blog`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS `sys_config`;
DROP TABLE IF EXISTS `notification`;
DROP TABLE IF EXISTS `note_view`;
DROP TABLE IF EXISTS `like_record`;
DROP TABLE IF EXISTS `follow`;
DROP TABLE IF EXISTS `favorite_record`;
DROP TABLE IF EXISTS `comment`;
DROP TABLE IF EXISTS `note_tag`;
DROP TABLE IF EXISTS `note`;
DROP TABLE IF EXISTS `tag`;
DROP TABLE IF EXISTS `topic`;
DROP TABLE IF EXISTS `operation_log`;
DROP TABLE IF EXISTS `user`;

-- ---------- 用户 ----------
CREATE TABLE `user` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '用户ID',
  `username` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户名（登录用）',
  `password` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '密码（BCrypt加密）',
  `nickname` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '昵称（显示用）',
  `email` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '邮箱',
  `user_pic` varchar(256) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '头像URL',
  `bio` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '个人简介',
  `gender` tinyint NOT NULL DEFAULT '0' COMMENT '性别：0未知 1男 2女',
  `birthday` date DEFAULT NULL COMMENT '生日',
  `location` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '所在城市',
  `followers_count` int NOT NULL DEFAULT '0' COMMENT '粉丝数',
  `following_count` int NOT NULL DEFAULT '0' COMMENT '关注数',
  `level` tinyint NOT NULL DEFAULT '1' COMMENT '等级：1普通 2白银 3黄金 4铂金 5钻石',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态：1正常 0禁用',
  `last_login_ip` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '最后登录IP',
  `last_login_time` datetime DEFAULT NULL COMMENT '最后登录时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  `role` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'user' COMMENT '角色：user普通用户 admin管理员',
  PRIMARY KEY (`id`),
  UNIQUE KEY `username` (`username`),
  KEY `idx_username` (`username`),
  KEY `idx_nickname` (`nickname`),
  KEY `idx_email` (`email`),
  KEY `idx_create_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户表';

-- ---------- 话题分类 ----------
CREATE TABLE `topic` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '分类ID',
  `topic_name` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '分类名称',
  `notes_count` int NOT NULL DEFAULT '0' COMMENT '文章数',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  `description` varchar(200) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '话题描述',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='文章分类表';

-- ---------- 标签 ----------
CREATE TABLE `tag` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '标签ID',
  `tag_name` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '标签名称',
  `tag_color` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '#409EFF' COMMENT '标签颜色',
  `notes_count` int DEFAULT '0' COMMENT '笔记数',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tag_name` (`tag_name`),
  KEY `idx_tag_name` (`tag_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='标签表';

-- ---------- 笔记 ----------
CREATE TABLE `note` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '文章ID',
  `title` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '文章标题',
  `content` varchar(1000) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '文字内容（最多1000字）',
  `images` json DEFAULT NULL COMMENT '图片数组，存储多张图片URL',
  `topic_id` int unsigned DEFAULT NULL,
  `location` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '地理位置',
  `cover_img` varchar(256) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '文章封面图',
  `state` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '草稿' COMMENT '文章状态：草稿/已发布/已下架',
  `views_count` int NOT NULL DEFAULT '0' COMMENT '浏览数',
  `likes_count` int NOT NULL DEFAULT '0' COMMENT '点赞数',
  `comments_count` int NOT NULL DEFAULT '0' COMMENT '评论数',
  `favorites_count` int NOT NULL DEFAULT '0' COMMENT '收藏数',
  `create_user` int unsigned NOT NULL COMMENT '创建人ID',
  `publish_time` datetime DEFAULT NULL COMMENT '发布时间（发布时自动填充）',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  `video` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '视频',
  `note_category` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '图文or视频',
  PRIMARY KEY (`id`),
  KEY `idx_title` (`title`),
  KEY `idx_state` (`state`),
  KEY `idx_create_user` (`create_user`),
  KEY `idx_publish_time` (`publish_time`),
  KEY `idx_views_count` (`views_count`),
  KEY `idx_likes_count` (`likes_count`),
  KEY `idx_topic_id` (`topic_id`),
  FULLTEXT KEY `idx_fulltext_title_content` (`title`,`content`) COMMENT '全文搜索索引',
  CONSTRAINT `fk_article_user` FOREIGN KEY (`create_user`) REFERENCES `user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_note_user` FOREIGN KEY (`create_user`) REFERENCES `user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_note_topic` FOREIGN KEY (`topic_id`) REFERENCES `topic` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='文章表';

-- ---------- 笔记-标签关联 ----------
CREATE TABLE `note_tag` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '关联ID',
  `note_id` int unsigned NOT NULL COMMENT '笔记ID',
  `tag_id` int unsigned NOT NULL COMMENT '标签ID',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_article_tag` (`note_id`,`tag_id`),
  KEY `idx_tag_id` (`tag_id`),
  CONSTRAINT `fk_article_tag_article` FOREIGN KEY (`note_id`) REFERENCES `note` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_article_tag_tag` FOREIGN KEY (`tag_id`) REFERENCES `tag` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='文章标签关联表';

-- ---------- 评论 ----------
CREATE TABLE `comment` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '评论ID',
  `note_id` int unsigned NOT NULL COMMENT '文章ID',
  `user_id` int unsigned NOT NULL COMMENT '评论者ID',
  `parent_id` int unsigned NOT NULL DEFAULT '0' COMMENT '父评论ID，0表示一级评论',
  `reply_to_user_id` int unsigned DEFAULT NULL COMMENT '回复目标用户ID',
  `content` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '评论内容',
  `likes_count` int NOT NULL DEFAULT '0' COMMENT '点赞数',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态：1正常 0删除',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  PRIMARY KEY (`id`),
  KEY `idx_article_id` (`note_id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_parent_id` (`parent_id`),
  KEY `idx_create_time` (`create_time`),
  KEY `fk_comment_reply_user` (`reply_to_user_id`),
  CONSTRAINT `fk_comment_user` FOREIGN KEY (`user_id`) REFERENCES `user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_comment_reply_user` FOREIGN KEY (`reply_to_user_id`) REFERENCES `user` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='评论表';

-- ---------- 收藏 ----------
CREATE TABLE `favorite_record` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `user_id` int unsigned NOT NULL COMMENT '用户ID',
  `target_id` int unsigned NOT NULL COMMENT '目标ID',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `target_type` int DEFAULT NULL COMMENT '目标类型：1-笔记，2-评论',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_target` (`user_id`,`target_type`,`target_id`),
  KEY `idx_user_id` (`user_id`),
  CONSTRAINT `fk_favorite_user` FOREIGN KEY (`user_id`) REFERENCES `user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='收藏记录表';

-- ---------- 关注 ----------
CREATE TABLE `follow` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `follower_id` int unsigned NOT NULL COMMENT '关注者ID',
  `following_id` int unsigned NOT NULL COMMENT '被关注者ID',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `status` tinyint DEFAULT '1' COMMENT '状态：1-正常，0-已取消',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_follow` (`follower_id`,`following_id`),
  KEY `idx_following_id` (`following_id`),
  CONSTRAINT `fk_follow_follower` FOREIGN KEY (`follower_id`) REFERENCES `user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_follow_following` FOREIGN KEY (`following_id`) REFERENCES `user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='关注表';

-- ---------- 点赞 ----------
CREATE TABLE `like_record` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `user_id` int unsigned NOT NULL COMMENT '用户ID',
  `target_type` tinyint NOT NULL COMMENT '目标类型：1笔记 2评论',
  `target_id` int unsigned NOT NULL COMMENT '目标ID',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_target` (`user_id`,`target_type`,`target_id`),
  KEY `idx_target` (`target_type`,`target_id`),
  CONSTRAINT `fk_like_user` FOREIGN KEY (`user_id`) REFERENCES `user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='点赞记录表';

-- ---------- 浏览记录 ----------
CREATE TABLE `note_view` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `note_id` int unsigned NOT NULL COMMENT '文章ID',
  `user_id` int unsigned DEFAULT NULL COMMENT '用户ID（可为空，表示未登录浏览）',
  `ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '浏览IP',
  `user_agent` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '浏览器UA',
  `view_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '浏览时间',
  PRIMARY KEY (`id`),
  KEY `idx_article_id` (`note_id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_view_time` (`view_time`),
  CONSTRAINT `fk_view_article` FOREIGN KEY (`note_id`) REFERENCES `note` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='文章浏览记录表';

-- ---------- 通知（个人行 + 系统广播） ----------
CREATE TABLE `notification` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '通知ID',
  `user_id` int unsigned NOT NULL COMMENT '接收者ID',
  `from_user_id` int unsigned NOT NULL COMMENT '触发者ID',
  `type` tinyint NOT NULL COMMENT '通知类型：1点赞笔记 2点赞评论 3评论笔记 4关注 5系统',
  `target_type` tinyint DEFAULT NULL COMMENT '目标类型：1文章 2评论',
  `target_id` int unsigned DEFAULT NULL COMMENT '目标ID',
  `content` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '通知内容',
  `is_read` tinyint NOT NULL DEFAULT '0' COMMENT '是否已读：0未读 1已读',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  `title` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '通知标题',
  `priority` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT 'normal' COMMENT '优先级：normal/important/urgent',
  `status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT 'draft' COMMENT '状态：draft/published',
  `batch_id` int DEFAULT NULL COMMENT '广播通知分组ID（同一广播所有用户行共享）',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`,`is_read`),
  KEY `idx_create_time` (`create_time`),
  KEY `fk_notification_from_user` (`from_user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='消息通知表';

-- ---------- 操作日志 ----------
CREATE TABLE `operation_log` (
  `id` int NOT NULL AUTO_INCREMENT,
  `operator` varchar(50) DEFAULT NULL COMMENT '操作人',
  `module` varchar(50) DEFAULT NULL COMMENT '模块',
  `action` varchar(20) DEFAULT NULL COMMENT '操作类型',
  `detail` varchar(500) DEFAULT NULL COMMENT '操作详情',
  `ip` varchar(50) DEFAULT NULL COMMENT 'IP地址',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
  PRIMARY KEY (`id`),
  KEY `idx_operator` (`operator`),
  KEY `idx_module` (`module`),
  KEY `idx_create_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='操作日志表';

-- ---------- 系统配置 ----------
CREATE TABLE `sys_config` (
  `id` int unsigned NOT NULL AUTO_INCREMENT COMMENT '配置ID',
  `config_key` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '配置键',
  `config_value` text COLLATE utf8mb4_unicode_ci COMMENT '配置值',
  `config_desc` varchar(200) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '配置描述',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_config_key` (`config_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='系统配置表';

SET FOREIGN_KEY_CHECKS = 1;
