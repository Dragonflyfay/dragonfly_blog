-- ============================================
-- Dragonfly Blog 开发环境种子数据
--
-- 用途：init.sql 建表后，为本地开发灌入可浏览的数据。
-- 执行：mysql -h127.0.0.1 -uroot -p < src/main/resources/db/seed_dev_data.sql
-- 可重复执行：脚本开头会清空业务表。
--
-- 账号：全部种子账号密码统一为 123456（BCrypt cost 10，$2a$ 前缀，
--       与 PasswordUtils 的 BCryptPasswordEncoder(10) 兼容）。
--       仅本地开发使用，不要带到公网环境。
-- 图片/视频：picsum.photos 与公开示例 mp4，占位素材，非本项目 OSS 资源。
-- 笔记 location 全部留空：地图定位功能暂缓实现，不造无效数据。
-- ============================================

USE `dragonfly_blog`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE `notification`;
TRUNCATE TABLE `note_view`;
TRUNCATE TABLE `like_record`;
TRUNCATE TABLE `follow`;
TRUNCATE TABLE `favorite_record`;
TRUNCATE TABLE `comment`;
TRUNCATE TABLE `note_tag`;
TRUNCATE TABLE `note`;
TRUNCATE TABLE `tag`;
TRUNCATE TABLE `topic`;
TRUNCATE TABLE `operation_log`;
TRUNCATE TABLE `user`;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------- 用户（1 super_admin + 1 admin + 10 普通用户）----------
-- password 列的值均为明文 123456 的 BCrypt 哈希
SET @pw = '$2a$10$bIy/dbahNEZ2WF9plRjhmOzBVymLBooXVdwa3i4xtTSceAWvAuwIS';

INSERT INTO `user` (`id`, `username`, `password`, `nickname`, `email`, `user_pic`, `bio`,
                    `gender`, `birthday`, `location`, `level`, `status`, `role`, `create_time`, `update_time`) VALUES
(1,  'dragonfly', @pw, '蜻蜓大王', 'dragonfly@example.com', 'https://picsum.photos/seed/avatar1/200/200',  '站长，记录一些走过的地方',       1, '1994-03-12', '成都', 5, 1, 'super_admin', '2026-01-05 10:00:00', NOW()),
(2,  'fay',       @pw, '范小南',   'fay@example.com',       'https://picsum.photos/seed/avatar2/200/200',  '后台运营，负责内容审核',           2, '1996-08-02', '杭州', 4, 1, 'admin',       '2026-01-08 11:20:00', NOW()),
(3,  'xiaoyu',    @pw, '小鱼儿',   'xiaoyu@example.com',    'https://picsum.photos/seed/avatar3/200/200',  '周末厨子，工作日写代码',           1, '1995-11-23', '上海', 3, 1, 'user',        '2026-02-01 09:15:00', NOW()),
(4,  'chenchen',  @pw, '沉默晨',   'chenchen@example.com',  'https://picsum.photos/seed/avatar4/200/200',  '拍照的人',                       0, '1993-05-30', '北京', 3, 1, 'user',        '2026-02-03 14:40:00', NOW()),
(5,  'lulu',      @pw, '露露酱',   'lulu@example.com',      'https://picsum.photos/seed/avatar5/200/200',  '油皮，成分党',                   2, '1998-01-17', '广州', 2, 1, 'user',        '2026-02-11 20:05:00', NOW()),
(6,  'ahe',       @pw, '阿和',     'ahe@example.com',       'https://picsum.photos/seed/avatar6/200/200',  '独自旅行爱好者',                 1, '1992-09-09', '昆明', 3, 1, 'user',        '2026-03-02 08:30:00', NOW()),
(7,  'moka',      @pw, '摩卡不加糖', 'moka@example.com',    'https://picsum.photos/seed/avatar7/200/200',  '咖啡和桌游',                     2, '1997-06-21', '南京', 2, 1, 'user',        '2026-03-19 16:50:00', NOW()),
(8,  'shanyue',   @pw, '山月',     'shanyue@example.com',   'https://picsum.photos/seed/avatar8/200/200',  '露营装备党，也在健身',           1, '1994-12-01', '重庆', 3, 1, 'user',        '2026-04-06 07:25:00', NOW()),
(9,  'taozi',     @pw, '桃子汽水', 'taozi@example.com',     'https://picsum.photos/seed/avatar9/200/200',  '大三在读，社团打杂',             2, '2003-04-14', '武汉', 1, 1, 'user',        '2026-04-22 19:35:00', NOW()),
(10, 'yichen',    @pw, '一辰',     'yichen@example.com',    'https://picsum.photos/seed/avatar10/200/200', '产品经理，转过一次岗',           1, '1991-07-08', '深圳', 4, 1, 'user',        '2026-05-10 13:10:00', NOW()),
(11, 'nana',      @pw, '楠楠子',   'nana@example.com',      'https://picsum.photos/seed/avatar11/200/200', '租房改造记录',                   2, '1999-02-27', '长沙', 2, 1, 'user',        '2026-06-15 10:45:00', NOW()),
(12, 'siqifan',   @pw, '思齐凡',   'siqifan@example.com',   'https://picsum.photos/seed/avatar12/200/200', '跑步第4年',                      1, '1990-10-19', '西安', 3, 0, 'user',        '2026-07-01 18:00:00', NOW());

-- ---------- 话题（10 个）----------
INSERT INTO `topic` (`id`, `topic_name`, `description`, `create_time`, `update_time`) VALUES
(1,  '旅行', '路线、交通、住宿和避坑',            '2026-01-10 10:00:00', NOW()),
(2,  '美食', '探店、家常菜和半成品',              '2026-01-10 10:00:00', NOW()),
(3,  '美妆', '护肤、彩妆与空瓶记录',              '2026-01-10 10:00:00', NOW()),
(4,  '摄影', '器材、参数与后期',                  '2026-01-10 10:00:00', NOW()),
(5,  '游戏', '主机、独立游戏与桌游',              '2026-02-01 09:30:00', NOW()),
(6,  '职场', '协作、简历与工作方法',              '2026-02-01 09:30:00', NOW()),
(7,  '家居', '收纳、改造与小家电',                '2026-02-20 15:00:00', NOW()),
(8,  '露营', '装备、营地与季节经验',              '2026-03-05 11:00:00', NOW()),
(9,  '校园', '学习、社团与升学',                  '2026-03-20 08:40:00', NOW()),
(10, '健身', '训练、饮食与体态',                  '2026-04-01 20:00:00', NOW());

-- ---------- 笔记（44 篇图文 + 4 篇草稿/下架 + 全部视频类见末尾）----------
-- 计数列先置 0，末尾按实际关联记录重算，保证与记录表一致
INSERT INTO `note` (`id`, `title`, `content`, `images`, `video`, `cover_img`, `note_category`,
                    `topic_id`, `location`, `state`, `views_count`, `likes_count`, `comments_count`, `favorites_count`,
                    `create_user`, `publish_time`, `create_time`, `update_time`) VALUES
(1,  '川西自驾7天环线，附逐日路书', '康定—新都桥—塔公—道孚—色达—马尔康，全程约1600公里。第3天开始海拔上升明显，前一晚不要饮酒。路书按每天出发时间整理，含加油站位置。', JSON_ARRAY('https://picsum.photos/seed/n1a/800/600','https://picsum.photos/seed/n1b/800/600','https://picsum.photos/seed/n1c/800/600'), NULL, 'https://picsum.photos/seed/n1a/800/600', 'image', 1, NULL, '已发布', 0, 0, 0, 0, 6,  '2026-09-28 08:00:00', '2026-09-28 07:50:00', NOW()),
(2,  '淡季去厦门，鼓浪屿避人指南', '工作日早班船几乎不用排队。岛上值得留时间的是鹿礁路以北的老别墅群，龙头路一带商业化严重，快速走过即可。', JSON_ARRAY('https://picsum.photos/seed/n2a/800/600','https://picsum.photos/seed/n2b/800/600'), NULL, 'https://picsum.photos/seed/n2a/800/600', 'image', 1, NULL, '已发布', 0, 0, 0, 0, 3,  '2026-09-30 12:30:00', '2026-09-30 12:00:00', NOW()),
(3,  '一人去的丽江，三天两夜不踩雷', '住在古城南门附近，早晚安静。束河比丽江古城松散，适合不带行程地闲逛。雨崩这次没去成，留到下次。', JSON_ARRAY('https://picsum.photos/seed/n3a/800/600','https://picsum.photos/seed/n3b/800/600'), NULL, 'https://picsum.photos/seed/n3a/800/600', 'image', 1, NULL, '已发布', 0, 0, 0, 0, 6,  '2026-10-03 19:10:00', '2026-10-03 18:40:00', NOW()),
(4,  '青海湖环湖骑行记录', '分两天骑完，黑马河段风最大。补胎工具一定带两套，环湖公路落石段比想象的多的多。', JSON_ARRAY('https://picsum.photos/seed/n4a/800/600','https://picsum.photos/seed/n4b/800/600'), NULL, 'https://picsum.photos/seed/n4a/800/600', 'image', 1, NULL, '已发布', 0, 0, 0, 0, 8,  '2026-10-08 15:20:00', '2026-10-08 15:00:00', NOW()),
(5,  '在家复刻萨莉亚，成本不到30', '培根芝士焗饭的关键是芝士分两次加，第一次铺底第二次盖面。鸡尾酒虾的酱汁用蛋黄酱加少许Tabasco就够。', JSON_ARRAY('https://picsum.photos/seed/n5a/800/600','https://picsum.photos/seed/n5b/800/600'), NULL, 'https://picsum.photos/seed/n5a/800/600', 'image', 2, NULL, '已发布', 0, 0, 0, 0, 3,  '2026-10-11 21:00:00', '2026-10-11 20:30:00', NOW()),
(6,  '老城区的十家面馆，吃到第三家就饱了', '按人均排序记录。只有两家是我会回头吃的：一家是干馏，另一家是清汤臊子。其余的营销声量大于实际水平。', JSON_ARRAY('https://picsum.photos/seed/n6a/800/600','https://picsum.photos/seed/n6b/800/600','https://picsum.photos/seed/n6c/800/600'), NULL, 'https://picsum.photos/seed/n6a/800/600', 'image', 2, NULL, '已发布', 0, 0, 0, 0, 5,  '2026-10-14 11:40:00', '2026-10-14 11:20:00', NOW()),
(7,  '空气炸锅半成品红黑榜', '红薯条和鸡米花表现稳定，冷冻薯饼完全不行。同一款东西不同品牌差距很大，写在清单里了。', JSON_ARRAY('https://picsum.photos/seed/n7a/800/600','https://picsum.photos/seed/n7b/800/600'), NULL, 'https://picsum.photos/seed/n7a/800/600', 'image', 2, NULL, '已发布', 0, 0, 0, 0, 7,  '2026-10-17 18:20:00', '2026-10-17 18:00:00', NOW()),
(8,  '周末brunch：班尼迪克蛋翻车实录', '荷兰酱第三次才成功，关键在于黄油要放凉到勉强流动。水波蛋加白醋是有效的，但时间要压到3分钟。', JSON_ARRAY('https://picsum.photos/seed/n8a/800/600'), NULL, 'https://picsum.photos/seed/n8a/800/600', 'image', 2, NULL, '已发布', 0, 0, 0, 0, 11, '2026-10-20 09:50:00', '2026-10-20 09:30:00', NOW()),
(9,  '油皮半年空瓶记录，贵价并不一定好用', '总共空瓶19件。含酒精的二次清洁水对我有效，主打修复的面霜在夏天普遍偏厚。防晒只回购了两支。', JSON_ARRAY('https://picsum.photos/seed/n9a/800/600','https://picsum.photos/seed/n9b/800/600'), NULL, 'https://picsum.photos/seed/n9a/800/600', 'image', 3, NULL, '已发布', 0, 0, 0, 0, 5,  '2026-10-23 22:10:00', '2026-10-23 21:40:00', NOW()),
(10, '平价眉笔横评，七支里留下两支', '画法影响比笔本身更大。两支留下的都是极细三角笔芯，显色度中等的更适合新手补救。', JSON_ARRAY('https://picsum.photos/seed/n10a/800/600','https://picsum.photos/seed/n10b/800/600'), NULL, 'https://picsum.photos/seed/n10a/800/600', 'image', 3, NULL, '已发布', 0, 0, 0, 0, 5,  '2026-10-26 20:00:00', '2026-10-26 19:30:00', NOW()),
(11, '黄黑皮显白口红实测', '同一支口红在冷白皮和黄皮上完全是两个东西。拍了无滤镜对比图，带橘调的比带粉调的安全得多。', JSON_ARRAY('https://picsum.photos/seed/n11a/800/600','https://picsum.photos/seed/n11b/800/600','https://picsum.photos/seed/n11c/800/600'), NULL, 'https://picsum.photos/seed/n11a/800/600', 'image', 3, NULL, '已发布', 0, 0, 0, 0, 9,  '2026-10-29 17:25:00', '2026-10-29 17:00:00', NOW()),
(12, '化妆台清理，扔了三分之一', '按开封时间倒序整理，过期的全部丢掉。留下的都是三个月内真的用过的，台面终于放得下水瓶。', JSON_ARRAY('https://picsum.photos/seed/n12a/800/600'), NULL, 'https://picsum.photos/seed/n12a/800/600', 'image', 3, NULL, '已发布', 0, 0, 0, 0, 11, '2026-11-01 10:15:00', '2026-11-01 10:00:00', NOW()),
(13, '用两年前的旧手机，也能拍出满意的照片', '不聊参数，只说三件有用的事：贴地平线、避开正午、把主体放满画面。附样片。', JSON_ARRAY('https://picsum.photos/seed/n13a/800/600','https://picsum.photos/seed/n13b/800/600'), NULL, 'https://picsum.photos/seed/n13a/800/600', 'image', 4, NULL, '已发布', 0, 0, 0, 0, 4,  '2026-11-02 08:45:00', '2026-11-02 08:30:00', NOW()),
(14, '城市夜景初学者参数参考', 'ISO 100、f/8、快门 10-20 秒，配三脚架。灯轨不好拍多半是前景太亮，先把路灯挡住再试。', JSON_ARRAY('https://picsum.photos/seed/n14a/800/600','https://picsum.photos/seed/n14b/800/600'), NULL, 'https://picsum.photos/seed/n14a/800/600', 'image', 4, NULL, '已发布', 0, 0, 0, 0, 4,  '2026-11-04 23:10:00', '2026-11-04 23:00:00', NOW()),
(15, '胶片入门，从一卷 Kodak Gold 开始', '感光度100的日光卷，晴天表现好，室内基本靠闪光灯。冲扫店选有C-41恒温的，色差小很多。', JSON_ARRAY('https://picsum.photos/seed/n15a/800/600','https://picsum.photos/seed/n15b/800/600','https://picsum.photos/seed/n15c/800/600'), NULL, 'https://picsum.photos/seed/n15a/800/600', 'image', 4, NULL, '已发布', 0, 0, 0, 0, 8,  '2026-11-06 16:00:00', '2026-11-06 15:40:00', NOW()),
(16, '拍人像：反光板重要还是后期重要', '自然光条件下反光板的作用被低估了。后期只能救色偏，救不回硬光下眼睛里的阴影。', JSON_ARRAY('https://picsum.photos/seed/n16a/800/600','https://picsum.photos/seed/n16b/800/600'), NULL, 'https://picsum.photos/seed/n16a/800/600', 'image', 4, NULL, '已发布', 0, 0, 0, 0, 4,  '2026-11-08 13:35:00', '2026-11-08 13:20:00', NOW()),
(17, '艾尔登法环 DLC 无剧情感想', '地图密度比本体高，但引导几乎为零。前五次进图都在找路，第七次才开始享受。', JSON_ARRAY('https://picsum.photos/seed/n17a/800/600'), NULL, 'https://picsum.photos/seed/n17a/800/600', 'image', 5, NULL, '已发布', 0, 0, 0, 0, 7,  '2026-11-09 22:40:00', '2026-11-09 22:20:00', NOW()),
(18, 'Switch 二手购入清单', '验机看摇杆漂移和卡槽读盘。主机可以买二手，游戏卡带建议全新，差价不值得冒险。', JSON_ARRAY('https://picsum.photos/seed/n18a/800/600','https://picsum.photos/seed/n18b/800/600'), NULL, 'https://picsum.photos/seed/n18a/800/600', 'image', 5, NULL, '已发布', 0, 0, 0, 0, 7,  '2026-11-10 19:15:00', '2026-11-10 19:00:00', NOW()),
(19, '只玩独立游戏的一年', '数了一下通关清单，一共22款。放弃3A之后反而玩得更快，也更容易坚持写完评价。', JSON_ARRAY('https://picsum.photos/seed/n19a/800/600','https://picsum.photos/seed/n19b/800/600'), NULL, 'https://picsum.photos/seed/n19a/800/600', 'image', 5, NULL, '已发布', 0, 0, 0, 0, 10, '2026-11-11 20:50:00', '2026-11-11 20:30:00', NOW()),
(20, '桌游新手也能上手的五款', '带过七八批人来店里玩，这五款从未冷场。人数不足时首选双人向，规则讲解控制在5分钟内。', JSON_ARRAY('https://picsum.photos/seed/n20a/800/600','https://picsum.photos/seed/n20b/800/600'), NULL, 'https://picsum.photos/seed/n20a/800/600', 'image', 5, NULL, '已发布', 0, 0, 0, 0, 7,  '2026-11-12 15:05:00', '2026-11-12 14:50:00', NOW()),
(21, '工作三年，我重新理解了"靠谱"', '靠谱不是响应快，而是让协作方不用追问第二遍。写了两周的总结，举了三个自己踩过的例子。', NULL, NULL, 'https://picsum.photos/seed/n21a/800/600', 'image', 6, NULL, '已发布', 0, 0, 0, 0, 10, '2026-11-13 08:20:00', '2026-11-13 08:00:00', NOW()),
(22, '简历改了11版之后的经验', '删掉所有"参与""协助"，只留能量化结果的动作。改完之后面试邀约从两周三个变成三天一个。', NULL, NULL, 'https://picsum.photos/seed/n22a/800/600', 'image', 6, NULL, '已发布', 0, 0, 0, 0, 10, '2026-11-13 21:30:00', '2026-11-13 21:10:00', NOW()),
(23, '转岗做产品的一次失败尝试', '半年后回到了原岗位。技术判断力和需求取舍是完全不同的肌肉，我当时错估了迁移成本。', NULL, NULL, 'https://picsum.photos/seed/n23a/800/600', 'image', 6, NULL, '已发布', 0, 0, 0, 0, 10, '2026-11-14 10:40:00', '2026-11-14 10:20:00', NOW()),
(24, '会议纪要怎么写才有人看', '结论前置，责任到人，只留待办和截止时间。超过一屏的纪要没人会读完，我把自己团队的模板贴了出来。', NULL, NULL, 'https://picsum.photos/seed/n24a/800/600', 'image', 6, NULL, '已发布', 0, 0, 0, 0, 2,  '2026-11-14 18:00:00', '2026-11-14 17:40:00', NOW()),
(25, '89平小户型收纳改造前后', '主要动作是把所有零散物品塞进带抽屉的柜体，台面清空。附五金件清单和踩过的两个坑。', JSON_ARRAY('https://picsum.photos/seed/n25a/800/600','https://picsum.photos/seed/n25b/800/600','https://picsum.photos/seed/n25c/800/600'), NULL, 'https://picsum.photos/seed/n25a/800/600', 'image', 7, NULL, '已发布', 0, 0, 0, 0, 11, '2026-11-05 12:10:00', '2026-11-05 12:00:00', NOW()),
(26, '租房也能装的智能灯', '全部走 Zigbee 灯泡加网关，不动线路。搬家时把网关和灯泡一起拆走，房东看不出改动。', JSON_ARRAY('https://picsum.photos/seed/n26a/800/600','https://picsum.photos/seed/n26b/800/600'), NULL, 'https://picsum.photos/seed/n26a/800/600', 'image', 7, NULL, '已发布', 0, 0, 0, 0, 11, '2026-11-07 20:25:00', '2026-11-07 20:10:00', NOW()),
(27, '阳台改造成工作台', '承重和防水是两件事，都要查。桌子选了可折叠的，晾衣服时能收起来，实测两个月不冲突。', JSON_ARRAY('https://picsum.photos/seed/n27a/800/600','https://picsum.photos/seed/n27b/800/600'), NULL, 'https://picsum.photos/seed/n27a/800/600', 'image', 7, NULL, '已发布', 0, 0, 0, 0, 11, '2026-11-09 11:30:00', '2026-11-09 11:10:00', NOW()),
(28, '用了两年才来评的扫地机器人', '越障能力比吸力重要，边刷缠绕是这代机型的通病。两年总成本主要在耗材，比想象的高。', JSON_ARRAY('https://picsum.photos/seed/n28a/800/600'), NULL, 'https://picsum.photos/seed/n28a/800/600', 'image', 7, NULL, '已发布', 0, 0, 0, 0, 12, '2026-11-10 09:00:00', '2026-11-10 08:40:00', NOW()),
(29, '新手第一套露营装备清单', '预算五千以内怎么分。帐篷和睡袋优先，炉具和桌椅都可以先借，我这套用了两个季节还没换。', JSON_ARRAY('https://picsum.photos/seed/n29a/800/600','https://picsum.photos/seed/n29b/800/600'), NULL, 'https://picsum.photos/seed/n29a/800/600', 'image', 8, NULL, '已发布', 0, 0, 0, 0, 8,  '2026-10-18 16:20:00', '2026-10-18 16:00:00', NOW()),
(30, '免扎营的天幕怎么选', '六角比八角省事，涂银比黑胶凉快但不抗老化。附三个支架高度的实测照片。', JSON_ARRAY('https://picsum.photos/seed/n30a/800/600','https://picsum.photos/seed/n30b/800/600'), NULL, 'https://picsum.photos/seed/n30a/800/600', 'image', 8, NULL, '已发布', 0, 0, 0, 0, 8,  '2026-10-22 14:50:00', '2026-10-22 14:30:00', NOW()),
(31, '秋季营地实测，风比冷更难受', '凌晨四度不算难熬，阵风七级才是。地钉的角度和数量直接决定你后半夜要不要起来补钉。', JSON_ARRAY('https://picsum.photos/seed/n31a/800/600','https://picsum.photos/seed/n31b/800/600'), NULL, 'https://picsum.photos/seed/n31a/800/600', 'image', 8, NULL, '已发布', 0, 0, 0, 0, 8,  '2026-10-27 21:15:00', '2026-10-27 21:00:00', NOW()),
(32, '一个人露营的两个夜晚', '选了离停车点三百米以内的营位，心里踏实很多。第二次学会了提前把炉具在白天试过火。', JSON_ARRAY('https://picsum.photos/seed/n32a/800/600'), NULL, 'https://picsum.photos/seed/n32a/800/600', 'image', 8, NULL, '已发布', 0, 0, 0, 0, 6,  '2026-11-01 19:40:00', '2026-11-01 19:20:00', NOW()),
(33, '图书馆闭馆前一小时的最佳座位', '统计了三周，靠东墙第二排的空位率最低但光线最稳。带耳塞比抢插座更重要。', JSON_ARRAY('https://picsum.photos/seed/n33a/800/600'), NULL, 'https://picsum.photos/seed/n33a/800/600', 'image', 9, NULL, '已发布', 0, 0, 0, 0, 9,  '2026-11-03 22:00:00', '2026-11-03 21:40:00', NOW()),
(34, '考研二战，我在自习室看到的坚持', '记录了几位研友的时间表。真正拉开差距的不是时长，而是每天复盘的那二十分钟。', JSON_ARRAY('https://picsum.photos/seed/n34a/800/600','https://picsum.photos/seed/n34b/800/600'), NULL, 'https://picsum.photos/seed/n34a/800/600', 'image', 9, NULL, '已发布', 0, 0, 0, 0, 9,  '2026-11-06 20:30:00', '2026-11-06 20:10:00', NOW()),
(35, '社团招新做海报学到的东西', '第一次做的海报信息太密，被学长直接推翻。文字层级、留白和一句能记住的标语，比配色重要。', JSON_ARRAY('https://picsum.photos/seed/n35a/800/600','https://picsum.photos/seed/n35b/800/600'), NULL, 'https://picsum.photos/seed/n35a/800/600', 'image', 9, NULL, '已发布', 0, 0, 0, 0, 9,  '2026-11-11 17:10:00', '2026-11-11 16:50:00', NOW()),
(36, '期末周的时间分配', '按科目权重排了八天，把最难的排在第二天而不是最后。睡够六小时比多背两页有效。', JSON_ARRAY('https://picsum.photos/seed/n36a/800/600'), NULL, 'https://picsum.photos/seed/n36a/800/600', 'image', 9, NULL, '已发布', 0, 0, 0, 0, 3,  '2026-11-12 23:20:00', '2026-11-12 23:00:00', NOW()),
(37, '硬拉从60kg到100kg，我改了哪三个细节', '呼吸、起始臀位和杠铃路径。第一周只改呼吸，第二周才动姿势，急于一起改会全乱。', JSON_ARRAY('https://picsum.photos/seed/n37a/800/600','https://picsum.photos/seed/n37b/800/600'), NULL, 'https://picsum.photos/seed/n37a/800/600', 'image', 10, NULL, '已发布', 0, 0, 0, 0, 8,  '2026-10-25 07:30:00', '2026-10-25 07:10:00', NOW()),
(38, '居家三个月，无器械也能练', '只用一对可调哑铃和一条弹力带。计划是四天循环，主要问题是负荷增长太快，第六周就见底了。', JSON_ARRAY('https://picsum.photos/seed/n38a/800/600'), NULL, 'https://picsum.photos/seed/n38a/800/600', 'image', 10, NULL, '已发布', 0, 0, 0, 0, 12, '2026-10-30 19:50:00', '2026-10-30 19:30:00', NOW()),
(39, '跑步配速从7分降到5分半', '没有加量，而是把每周两次改成一次间歇一次长距离。心率区间比配速更值得盯。', JSON_ARRAY('https://picsum.photos/seed/n39a/800/600','https://picsum.photos/seed/n39b/800/600'), NULL, 'https://picsum.photos/seed/n39a/800/600', 'image', 10, NULL, '已发布', 0, 0, 0, 0, 12, '2026-11-04 06:40:00', '2026-11-04 06:20:00', NOW()),
(40, '体脂率下降后饮食的变化', '蛋白质按体重算，蔬菜量翻倍。减掉的基本是零食，而不是主食。', JSON_ARRAY('https://picsum.photos/seed/n40a/800/600'), NULL, 'https://picsum.photos/seed/n40a/800/600', 'image', 10, NULL, '已发布', 0, 0, 0, 0, 12, '2026-11-08 12:00:00', '2026-11-08 11:40:00', NOW()),
(41, '【vlog】周末去了趟郊区的旧书市集', '摊主多是附近高校退休的老师，便宜不了但能捡到货。市集下午两点后人最多。', JSON_ARRAY('https://picsum.photos/seed/n41a/800/600'), 'https://www.w3schools.com/html/mov_bbb.mp4', 'https://picsum.photos/seed/n41v/800/600', 'video', 5, NULL, '已发布', 0, 0, 0, 0, 7,  '2026-11-15 10:30:00', '2026-11-15 10:00:00', NOW()),
(42, '【实拍】十平米小房间改造过程', '两天地板、一天家具。最贵的不是材料而是工具租赁，能借就别租。', JSON_ARRAY('https://picsum.photos/seed/n42a/800/600'), 'https://www.w3schools.com/html/mov_bbb.mp4', 'https://picsum.photos/seed/n42v/800/600', 'video', 7, NULL, '已发布', 0, 0, 0, 0, 11, '2026-11-15 20:10:00', '2026-11-15 20:00:00', NOW()),
(43, '【教程】一分钟学会打光', '单灯加一面白墙就够了。灯位比灯的品牌重要得多，示范了三种错误摆法。', JSON_ARRAY('https://picsum.photos/seed/n43a/800/600'), 'https://www.w3schools.com/html/mov_bbb.mp4', 'https://picsum.photos/seed/n43v/800/600', 'video', 4, NULL, '已发布', 0, 0, 0, 0, 4,  '2026-11-16 09:20:00', '2026-11-16 09:00:00', NOW()),
(44, '【记录】第一次做手冲咖啡', '粉水比1:15，水温92度。第三壶才喝到不涩的，研磨度太细会堵滤纸。', JSON_ARRAY('https://picsum.photos/seed/n44a/800/600'), 'https://www.w3schools.com/html/mov_bbb.mp4', 'https://picsum.photos/seed/n44v/800/600', 'video', 2, NULL, '已发布', 0, 0, 0, 0, 3,  '2026-11-16 15:45:00', '2026-11-16 15:30:00', NOW()),
(45, '【草稿】想写的相机横评，还没拍完', '六台机器都到手了，样片只拍完三台。等天气。', JSON_ARRAY('https://picsum.photos/seed/n45a/800/600'), NULL, 'https://picsum.photos/seed/n45a/800/600', 'image', 4, NULL, '草稿', 0, 0, 0, 0, 4, NULL, '2026-11-16 22:00:00', NOW()),
(46, '【草稿】整理一份常买的厨具清单', '先记着，用满三个月再发。', NULL, NULL, 'https://picsum.photos/seed/n46a/800/600', 'image', 2, NULL, '草稿', 0, 0, 0, 0, 3, NULL, '2026-11-17 08:30:00', NOW()),
(47, '【下架】某品牌洗地机使用报告', '涉及未证实的售后纠纷，先下架处理。', JSON_ARRAY('https://picsum.photos/seed/n47a/800/600'), NULL, 'https://picsum.photos/seed/n47a/800/600', 'image', 7, NULL, '已下架', 0, 0, 0, 0, 12, '2026-10-15 11:00:00', '2026-11-14 16:00:00', NOW()),
(48, '【记录】带狗子去海边', '浅滩区允许，礁石区有标识禁止。回程洗车点比想象中少，提前查好。', JSON_ARRAY('https://picsum.photos/seed/n48a/800/600','https://picsum.photos/seed/n48b/800/600'), NULL, 'https://picsum.photos/seed/n48a/800/600', 'image', 1, NULL, '已发布', 0, 0, 0, 0, 6, '2026-11-17 12:00:00', '2026-11-17 11:40:00', NOW());

-- ---------- 评论（含二级回复）----------
INSERT INTO `comment` (`id`, `note_id`, `user_id`, `parent_id`, `reply_to_user_id`, `content`, `create_time`) VALUES
(1,  1,  3,  0,  NULL, '路书保存了，请问色达段需要提前几天预约？',                    '2026-09-28 10:12:00'),
(2,  1,  6,  1,  3,    '提前三天在小程序上约，当天刷身份证进。',                      '2026-09-28 11:03:00'),
(3,  1,  8,  0,  NULL, '第三天的住宿有推荐吗，不想住帐篷营地。',                      '2026-09-29 09:40:00'),
(4,  2,  9,  0,  NULL, '早班船具体时间是多少，八点半那班还赶得上吗？',                '2026-09-30 13:20:00'),
(5,  2,  6,  4,  9,    '赶得上，东渡码头六点半就有班次。',                            '2026-09-30 14:05:00'),
(6,  5,  7,  0,  NULL, '芝士分两次加这个细节太关键了，我之前总是糊底。',              '2026-10-12 09:30:00'),
(7,  5,  11, 0,  NULL, '求一下烤盘尺寸，28厘米的够用吗。',                            '2026-10-12 20:15:00'),
(8,  6,  3,  0,  NULL, '干馏那家我也觉得是第一名，汤底太腻的一律不吃。',              '2026-10-14 13:10:00'),
(9,  6,  5,  0,  NULL, '这家排队时间成本很高，不值。',                                '2026-10-15 10:20:00'),
(10, 7,  11, 0,  NULL, '冷冻薯饼确实不行，试过三个牌子都一样。',                      '2026-10-17 21:00:00'),
(11, 9,  5,  0,  NULL, '空瓶记录比种草有用多了，等防晒那部分。',                      '2026-10-24 08:15:00'),
(12, 9,  9,  11, 5,    '防晒能补充一下用量吗，每次一元硬币够不够。',                  '2026-10-24 12:40:00'),
(13, 10, 5, 0,  NULL,  '极细三角笔芯确实更适合手抖的人。',                            '2026-10-26 22:10:00'),
(14, 11, 9, 0,  NULL,  '无滤镜对比这一点很重要，博主都开美颜了。',                    '2026-10-30 09:05:00'),
(15, 13, 4, 0,  NULL,  '把主体放满画面，这条对手机摄影提升最大。',                    '2026-11-02 11:30:00'),
(16, 13, 8, 15, 4,     '同意，我习惯退两步构图，结果主体小到看不清。',                '2026-11-02 15:20:00'),
(17, 14, 4, 0,  NULL,  '前景太亮这个说法很新鲜，回去试试。',                          '2026-11-05 00:30:00'),
(18, 15, 4, 0,  NULL,  'Gold 在阴影里偏品红，我后期都要拉一下。',                     '2026-11-06 19:45:00'),
(19, 17, 7, 0,  NULL,  '引导为零这句说到我心里了，找路找了四个小时。',                '2026-11-10 08:00:00'),
(20, 17, 10, 0, NULL,  '不看攻略直接玩其实更沉浸。',                                  '2026-11-10 12:30:00'),
(21, 18, 7, 0,  NULL,  '卡槽读盘这个检查项我完全没想到，学到了。',                    '2026-11-10 21:15:00'),
(22, 21, 2, 0,  NULL,  '不用追问第二遍，这个标准其实很高。',                          '2026-11-13 10:20:00'),
(23, 21, 10, 22, 2,    '确实，多数人的问题是答案给一半就要对方猜。',                  '2026-11-13 11:05:00'),
(24, 22, 10, 0, NULL,  '删掉"参与"之后字数反而变少了，信息量上升。',                  '2026-11-14 09:30:00'),
(25, 25, 12, 0, NULL,  '台面清空这条最实用，其他都是次要的。',                        '2026-11-05 18:20:00'),
(26, 26, 11, 0, NULL,  'Zigbee 方案对租房确实是最低门槛的。',                         '2026-11-08 10:00:00'),
(27, 29, 8, 0,  NULL,  '炉具可以先借这条很实在，我买了三件闲置。',                    '2026-10-19 14:30:00'),
(28, 31, 6, 0, NULL,   '阵风七级的时候地钉角度是唯一变量。',                          '2026-10-28 08:50:00'),
(29, 34, 9, 0, NULL,   '每天复盘二十分钟，这个我从没坚持下来。',                      '2026-11-07 22:30:00'),
(30, 37, 12, 0, NULL,  '一次只改一件事，这个原则适用于所有动作类训练。',              '2026-10-26 09:15:00'),
(31, 39, 8, 0,  NULL,  '心率区间这个说法更稳，配速容易受地形影响。',                  '2026-11-04 10:20:00'),
(32, 44, 3, 0, NULL,   '92度冲出来偏苦可以试89度。',                                  '2026-11-16 18:00:00'),
(33, 48, 9, 0, NULL,   '洗车这点太真实，上次我们在镇上找了二十分钟。',                '2026-11-17 14:20:00');

-- ---------- 点赞（笔记 + 评论，按稳定伪随机采样）----------
INSERT INTO `like_record` (`user_id`, `target_type`, `target_id`, `create_time`)
SELECT u.id, 1, n.id, DATE_ADD(n.publish_time, INTERVAL MOD(CRC32(CONCAT('lk', u.id, n.id)), 72) HOUR)
FROM `user` u CROSS JOIN `note` n
WHERE u.id <> n.create_user
  AND n.state = '已发布'
  AND MOD(CRC32(CONCAT('lk', u.id, '-', n.id)), 10) < 3;

INSERT INTO `like_record` (`user_id`, `target_type`, `target_id`, `create_time`)
SELECT u.id, 2, c.id, DATE_ADD(c.create_time, INTERVAL MOD(CRC32(CONCAT('cl', u.id, c.id)), 48) HOUR)
FROM `user` u CROSS JOIN `comment` c
WHERE u.id <> c.user_id
  AND MOD(CRC32(CONCAT('cl', u.id, '-', c.id)), 10) < 2;

-- ---------- 收藏 ----------
INSERT INTO `favorite_record` (`user_id`, `target_type`, `target_id`, `create_time`)
SELECT u.id, 1, n.id, DATE_ADD(n.publish_time, INTERVAL MOD(CRC32(CONCAT('fv', u.id, n.id)), 96) HOUR)
FROM `user` u CROSS JOIN `note` n
WHERE n.state = '已发布'
  AND MOD(CRC32(CONCAT('fv', u.id, '-', n.id)), 10) < 2;

-- ---------- 关注 ----------
INSERT INTO `follow` (`follower_id`, `following_id`, `status`, `create_time`, `update_time`)
SELECT a.id, b.id, 1, DATE_ADD(b.create_time, INTERVAL MOD(CRC32(CONCAT('fo', a.id, b.id)), 2000) MINUTE), NOW()
FROM `user` a JOIN `user` b ON a.id <> b.id
WHERE MOD(CRC32(CONCAT('fo', a.id, '-', b.id)), 10) < 3;

-- 取消关注的少数记录，用于验证 status 分支
UPDATE `follow` SET `status` = 0 WHERE MOD(CRC32(CONCAT('x', `id`)), 13) = 0;

-- ---------- 浏览记录 ----------
INSERT INTO `note_view` (`note_id`, `user_id`, `ip`, `user_agent`, `view_time`)
SELECT n.id, u.id, CONCAT('10.0.', MOD(CRC32(CONCAT('ip', u.id)), 254) + 1, '.', MOD(n.id, 250) + 1),
       'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/126.0 Safari/537.36',
       DATE_ADD(n.publish_time, INTERVAL MOD(CRC32(CONCAT('vw', u.id, n.id)), 240) HOUR)
FROM `user` u CROSS JOIN `note` n
WHERE n.state = '已发布'
  AND MOD(CRC32(CONCAT('vw', u.id, '-', n.id)), 10) < 6;

-- 未登录浏览（user_id 为空）
INSERT INTO `note_view` (`note_id`, `user_id`, `ip`, `user_agent`, `view_time`)
SELECT n.id, NULL, CONCAT('172.16.', MOD(n.id, 200) + 1, '.', MOD(CRC32(CONCAT('an', n.id)), 250) + 1),
       'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 Mobile Safari/605.1.15',
       DATE_ADD(n.publish_time, INTERVAL MOD(CRC32(CONCAT('an', n.id)), 120) HOUR)
FROM `note` n
WHERE n.state = '已发布'
  AND MOD(CRC32(CONCAT('an', n.id)), 10) < 4;

-- ---------- 通知：由互动记录反推，与 like_record / comment / follow 保持一致 ----------
-- type 1 点赞笔记
INSERT INTO `notification` (`user_id`, `from_user_id`, `type`, `target_type`, `target_id`, `content`, `is_read`, `create_time`)
SELECT n.create_user, l.user_id, 1, 1, n.id,
       CONCAT(u.nickname, ' 赞了你的笔记《', LEFT(n.title, 20), '》'),
       IF(MOD(l.id, 3) = 0, 0, 1), l.create_time
FROM `like_record` l
JOIN `note` n ON n.id = l.target_id
JOIN `user` u ON u.id = l.user_id
WHERE l.target_type = 1;

-- type 2 点赞评论
INSERT INTO `notification` (`user_id`, `from_user_id`, `type`, `target_type`, `target_id`, `content`, `is_read`, `create_time`)
SELECT c.user_id, l.user_id, 2, 2, c.id,
       CONCAT(u.nickname, ' 赞了你的评论'),
       IF(MOD(l.id, 4) = 0, 0, 1), l.create_time
FROM `like_record` l
JOIN `comment` c ON c.id = l.target_id
JOIN `user` u ON u.id = l.user_id
WHERE l.target_type = 2;

-- type 3 评论笔记（一级评论与回复都通知笔记作者）
INSERT INTO `notification` (`user_id`, `from_user_id`, `type`, `target_type`, `target_id`, `content`, `is_read`, `create_time`)
SELECT n.create_user, c.user_id, 3, 1, n.id,
       CONCAT(u.nickname, ' 评论了你的笔记《', LEFT(n.title, 20), '》'),
       IF(MOD(c.id, 3) = 0, 0, 1), c.create_time
FROM `comment` c
JOIN `note` n ON n.id = c.note_id
JOIN `user` u ON u.id = c.user_id
WHERE c.user_id <> n.create_user;

-- type 4 关注
INSERT INTO `notification` (`user_id`, `from_user_id`, `type`, `target_type`, `target_id`, `content`, `is_read`, `create_time`)
SELECT f.following_id, f.follower_id, 4, NULL, NULL,
       CONCAT(u.nickname, ' 关注了你'),
       IF(MOD(f.id, 5) = 0, 0, 1), f.create_time
FROM `follow` f
JOIN `user` u ON u.id = f.follower_id
WHERE f.status = 1;

-- ---------- 通知：系统广播，按"母版 + 个人行"架构 ----------
-- 母版：user_id=0，is_read=1，batch_id 指向自身
INSERT INTO `notification` (`user_id`, `from_user_id`, `type`, `target_type`, `target_id`, `content`, `title`,
                            `priority`, `status`, `batch_id`, `is_read`, `create_time`)
VALUES
(0, 1, 5, NULL, NULL, '社区新增「健身」话题，欢迎分享训练记录与饮食安排。', '新话题上线：健身', 'normal', 'published', NULL, 1, '2026-04-01 20:10:00'),
(0, 1, 5, NULL, NULL, '笔记图片与视频存储已迁移，历史笔记若出现图片失效请重新编辑保存。', '存储迁移公告', 'important', 'published', NULL, 1, '2026-08-20 09:00:00'),
(0, 1, 5, NULL, NULL, '密码找回已开通邮箱验证，忘记口令可通过注册邮箱自助重置。', '支持邮箱找回密码', 'normal', 'published', NULL, 1, '2026-09-16 10:30:00');

-- 个人行：跳过管理员（id 1、2），batch_id 取对应母版 ID
INSERT INTO `notification` (`user_id`, `from_user_id`, `type`, `target_type`, `target_id`, `content`, `title`,
                            `priority`, `status`, `batch_id`, `is_read`, `create_time`)
SELECT u.id, t.from_user_id, 5, NULL, NULL, t.content, t.title, t.priority, t.status, t.id,
       IF(u.id < 8, 1, 0), t.create_time
FROM `notification` t
CROSS JOIN `user` u
WHERE t.user_id = 0
  AND t.type = 5
  AND u.role = 'user';

-- 回填母版的 batch_id 指向自身
UPDATE `notification` SET `batch_id` = `id` WHERE `user_id` = 0 AND `type` = 5;

-- ---------- 操作日志 ----------
INSERT INTO `operation_log` (`operator`, `module`, `action`, `detail`, `ip`, `create_time`) VALUES
('dragonfly', '话题管理', '新增', '创建话题「健身」',                     '10.0.0.5', '2026-04-01 20:00:00'),
('dragonfly', '系统通知', '发布', '广播「支持邮箱找回密码」，覆盖 10 人',  '10.0.0.5', '2026-09-16 10:30:00'),
('fay',       '笔记管理', '下架', '下架笔记《某品牌洗地机使用报告》',       '10.0.0.7', '2026-11-14 16:00:00'),
('fay',       '笔记管理', '审核', '批量审核通过 12 篇笔记',                 '10.0.0.7', '2026-11-15 09:20:00'),
('fay',       '用户管理', '禁用', '禁用账号 siqifan',                       '10.0.0.7', '2026-11-16 17:45:00');

-- ---------- 计数一致性：以关联记录为准重算 ----------
UPDATE `note` n
SET n.likes_count = (SELECT COUNT(*) FROM `like_record` l WHERE l.target_type = 1 AND l.target_id = n.id),
    n.comments_count = (SELECT COUNT(*) FROM `comment` c WHERE c.note_id = n.id AND c.status = 1),
    n.favorites_count = (SELECT COUNT(*) FROM `favorite_record` f WHERE f.target_type = 1 AND f.target_id = n.id),
    n.views_count = (SELECT COUNT(*) FROM `note_view` v WHERE v.note_id = n.id);

UPDATE `comment` c
SET c.likes_count = (SELECT COUNT(*) FROM `like_record` l WHERE l.target_type = 2 AND l.target_id = c.id);

UPDATE `topic` t
SET t.notes_count = (SELECT COUNT(*) FROM `note` n WHERE n.topic_id = t.id AND n.state = '已发布');

UPDATE `user` u
SET u.followers_count = (SELECT COUNT(*) FROM `follow` f WHERE f.following_id = u.id AND f.status = 1),
    u.following_count = (SELECT COUNT(*) FROM `follow` f WHERE f.follower_id = u.id AND f.status = 1);
