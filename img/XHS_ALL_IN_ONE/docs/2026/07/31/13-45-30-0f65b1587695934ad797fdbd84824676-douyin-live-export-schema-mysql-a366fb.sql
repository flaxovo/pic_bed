-- 抖音直播采集导出 MySQL 表设计
-- 适用版本：MySQL 8.0.16+
-- 时间约定：collected_at 按 UTC 写入。

SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
SET time_zone = '+00:00';

-- 表：douyin_live_collection_records（抖音直播采集结果快照表）
CREATE TABLE IF NOT EXISTS douyin_live_collection_records (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部采集记录ID，不在对接视图中显示',
    keyword VARCHAR(255) NOT NULL COMMENT '本次搜索或采集使用的关键词',
    anchor_nickname VARCHAR(255) NULL COMMENT '采集时的主播昵称快照',
    douyin_account VARCHAR(191) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NULL COMMENT '主播公开抖音号',
    enterprise_verification_info TEXT NULL COMMENT '企业号名称、企业认证描述等展示信息',
    follower_count BIGINT UNSIGNED NULL COMMENT '标准化粉丝数，用于排序、筛选和统计',
    follower_count_display VARCHAR(64) NULL COMMENT '平台原始粉丝数展示值，例如12.3万',
    live_room_id VARCHAR(191) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NULL COMMENT '抖音直播间ID',
    live_stream_id VARCHAR(191) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NULL COMMENT '直播间推流ID或直播流ID',
    unicom_live_url VARCHAR(2048) NULL COMMENT '联通网络对应的直播间链接',
    mobile_live_url VARCHAR(2048) NULL COMMENT '移动网络对应的直播间链接',
    collected_at DATETIME(3) NOT NULL COMMENT '本次数据采集完成时间，按UTC存储',
    collection_status VARCHAR(24) NOT NULL COMMENT '采集状态：success、partial或failed',
    failure_reason TEXT NULL COMMENT '采集失败或部分成功时的失败原因',
    PRIMARY KEY (id),
    KEY ix_douyin_live_keyword_time (keyword, collected_at DESC, id),
    KEY ix_douyin_live_account_time (douyin_account, collected_at DESC, id),
    KEY ix_douyin_live_room_time (live_room_id, collected_at DESC, id),
    KEY ix_douyin_live_status_time (collection_status, collected_at DESC, id),
    CONSTRAINT ck_douyin_live_collection_status CHECK (collection_status IN ('success', 'partial', 'failed')),
    CONSTRAINT ck_douyin_live_failure_reason CHECK (collection_status <> 'failed' OR failure_reason IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='按关键词保存抖音主播和直播间每次采集结果的历史快照';

-- 视图：v_douyin_live_collection_export（抖音直播采集对接视图）
-- 只输出约定的13个业务字段，不显示内部主键。
CREATE OR REPLACE
    ALGORITHM = MERGE
    SQL SECURITY INVOKER
VIEW v_douyin_live_collection_export (
    `关键词`,
    `主播昵称`,
    `抖音号`,
    `企业认证信息`,
    `粉丝数`,
    `粉丝数展示值`,
    `直播间ID`,
    `直播间推流ID`,
    `联通直播间链接`,
    `移动直播间链接`,
    `采集时间`,
    `采集状态`,
    `失败原因`
) AS
SELECT
    keyword,
    anchor_nickname,
    douyin_account,
    enterprise_verification_info,
    follower_count,
    follower_count_display,
    live_room_id,
    live_stream_id,
    unicom_live_url,
    mobile_live_url,
    collected_at,
    collection_status,
    failure_reason
FROM douyin_live_collection_records;
