-- ============================================
-- 修复 comment / notification 缺失 update_time 列
-- 适用：已按旧版 init.sql 建库的环境；新库由 init.sql 直接建好，本脚本可重复执行
-- 执行：mysql -h127.0.0.1 -P3307 -uroot -p dragonfly_blog < 20261204_fix_update_time.sql
-- ============================================

USE `dragonfly_blog`;

SET @has_comment_update_time = (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = 'dragonfly_blog'
      AND TABLE_NAME = 'comment'
      AND COLUMN_NAME = 'update_time'
);
SET @sql = IF(@has_comment_update_time = 0,
    'ALTER TABLE `comment` ADD COLUMN `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT ''修改时间'' AFTER `create_time`',
    'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_notification_update_time = (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = 'dragonfly_blog'
      AND TABLE_NAME = 'notification'
      AND COLUMN_NAME = 'update_time'
);
SET @sql = IF(@has_notification_update_time = 0,
    'ALTER TABLE `notification` ADD COLUMN `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT ''修改时间'' AFTER `create_time`',
    'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
