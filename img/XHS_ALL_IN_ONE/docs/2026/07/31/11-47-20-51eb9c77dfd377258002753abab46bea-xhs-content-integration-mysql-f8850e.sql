-- 小红书内容独立对接库 MySQL DDL
-- 适用版本：MySQL 8.0.16+
-- 依赖：无。本文件不依赖原系统的 users、platform_accounts 或任务表。
-- 时间约定：所有 DATETIME(3) 使用 UTC，展示时由应用转换为 Asia/Shanghai。

SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
SET time_zone = '+00:00';

-- 表：xhs_posts（小红书帖子/笔记表）
CREATE TABLE xhs_posts (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '本地自增主键',
    note_id VARCHAR(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT '小红书笔记ID',
    title VARCHAR(512) NOT NULL DEFAULT '' COMMENT '笔记标题',
    content LONGTEXT NULL COMMENT '笔记正文，未抓取到时为空',
    author_name VARCHAR(255) NOT NULL DEFAULT '' COMMENT '笔记作者昵称',
    share_url VARCHAR(2048) NULL COMMENT '笔记分享链接或标准访问链接',
    like_count BIGINT UNSIGNED NULL COMMENT '点赞数，未知时为NULL，不用0代替未知',
    favorite_count BIGINT UNSIGNED NULL COMMENT '收藏数，未知时为NULL',
    comment_count BIGINT UNSIGNED NULL COMMENT '平台返回的评论总数，未知时为NULL',
    published_at DATETIME(3) NULL COMMENT '笔记在小红书的发布时间，UTC',
    ingested_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '该笔记首次写入本对接库的时间，UTC',
    first_crawled_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '第一次成功抓取到该笔记的时间，UTC',
    last_crawled_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '最近一次成功抓取该笔记的时间，UTC',
    crawl_batch_no VARCHAR(128) NULL COMMENT '最近一次抓取批次号或任务号，用于追溯',
    source_system VARCHAR(64) NOT NULL DEFAULT 'xhs_crawler' COMMENT '数据来源系统标识',
    download_status TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '下载状态：0未下载、1下载中、2已下载、3下载失败、4已跳过',
    is_downloaded TINYINT(1) GENERATED ALWAYS AS (download_status = 2) STORED COMMENT '是否已下载完成，由download_status自动生成',
    downloaded_at DATETIME(3) NULL COMMENT '下载完成时间，UTC',
    download_error TEXT NULL COMMENT '最近一次下载失败原因',
    review_status TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '人工核对状态：0未核对、1核对通过、2核对有误、3无需核对',
    is_manually_reviewed TINYINT(1) GENERATED ALWAYS AS (review_status <> 0) STORED COMMENT '是否已人工核对，由review_status自动生成',
    reviewed_by VARCHAR(128) NULL COMMENT '核对人标识，可存用户名、工号或外部用户ID',
    reviewed_at DATETIME(3) NULL COMMENT '最近一次人工核对时间，UTC',
    review_note VARCHAR(1000) NULL COMMENT '人工核对备注',
    source_status TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '来源状态：0未知、1正常、2平台已删除、3不可访问',
    raw_json JSON NULL COMMENT '最近一次小红书原始响应，用于审计和回溯',
    extra_json JSON NULL COMMENT '暂未标准化但需保留的扩展字段',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '本地记录最近更新时间，UTC',
    PRIMARY KEY (id),
    UNIQUE KEY uk_xhs_posts_note_id (note_id),
    KEY ix_xhs_posts_author (author_name),
    KEY ix_xhs_posts_published (published_at DESC, id),
    KEY ix_xhs_posts_batch (crawl_batch_no),
    KEY ix_xhs_posts_download (download_status, last_crawled_at, id),
    KEY ix_xhs_posts_review (review_status, ingested_at, id),
    KEY ix_xhs_posts_source_status (source_status, last_crawled_at, id),
    CONSTRAINT ck_xhs_posts_download_status CHECK (download_status IN (0, 1, 2, 3, 4)),
    CONSTRAINT ck_xhs_posts_review_status CHECK (review_status IN (0, 1, 2, 3)),
    CONSTRAINT ck_xhs_posts_source_status CHECK (source_status IN (0, 1, 2, 3))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='小红书帖子/笔记表，保存最新业务数据及独立对接状态';

-- 表：xhs_comments（小红书评论表）
CREATE TABLE xhs_comments (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '本地自增主键',
    note_id VARCHAR(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT '评论所属的小红书笔记ID',
    note_title VARCHAR(512) NOT NULL DEFAULT '' COMMENT '抓取评论时的笔记标题快照，便于评论表独立对接',
    comment_id VARCHAR(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT '小红书评论ID',
    comment_level SMALLINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '评论层级：一级评论为1，二级回复为2',
    comment_content TEXT NOT NULL COMMENT '评论内容',
    user_id VARCHAR(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NULL COMMENT '评论用户的小红书用户ID',
    user_name VARCHAR(255) NOT NULL DEFAULT '' COMMENT '评论用户昵称',
    like_count BIGINT UNSIGNED NULL COMMENT '评论点赞数，未知时为NULL',
    commented_at DATETIME(3) NULL COMMENT '评论在小红书的发布时间，UTC',
    ip_location VARCHAR(128) NULL COMMENT '小红书返回的IP属地',
    parent_comment_id VARCHAR(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NULL COMMENT '父评论ID，一级评论为NULL；允许父评论尚未入库',
    ingested_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '该评论首次写入本对接库的时间，UTC',
    first_crawled_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '第一次成功抓取到该评论的时间，UTC',
    last_crawled_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '最近一次成功抓取该评论的时间，UTC',
    crawl_batch_no VARCHAR(128) NULL COMMENT '最近一次抓取批次号或任务号，用于追溯',
    source_system VARCHAR(64) NOT NULL DEFAULT 'xhs_crawler' COMMENT '数据来源系统标识',
    download_status TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '数据下载/同步状态：0未下载、1下载中、2已下载、3下载失败、4已跳过',
    is_downloaded TINYINT(1) GENERATED ALWAYS AS (download_status = 2) STORED COMMENT '是否已下载完成，由download_status自动生成',
    downloaded_at DATETIME(3) NULL COMMENT '数据下载/同步完成时间，UTC',
    download_error TEXT NULL COMMENT '最近一次数据下载/同步失败原因',
    review_status TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '人工核对状态：0未核对、1核对通过、2核对有误、3无需核对',
    is_manually_reviewed TINYINT(1) GENERATED ALWAYS AS (review_status <> 0) STORED COMMENT '是否已人工核对，由review_status自动生成',
    reviewed_by VARCHAR(128) NULL COMMENT '核对人标识，可存用户名、工号或外部用户ID',
    reviewed_at DATETIME(3) NULL COMMENT '最近一次人工核对时间，UTC',
    review_note VARCHAR(1000) NULL COMMENT '人工核对备注',
    source_status TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '来源状态：0未知、1正常、2平台已删除、3不可访问',
    raw_json JSON NULL COMMENT '最近一次小红书原始评论数据，用于审计和回溯',
    extra_json JSON NULL COMMENT '暂未标准化但需保留的评论扩展字段',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '本地记录最近更新时间，UTC',
    PRIMARY KEY (id),
    UNIQUE KEY uk_xhs_comments_note_comment (note_id, comment_id),
    KEY ix_xhs_comments_note_time (note_id, commented_at DESC, id),
    KEY ix_xhs_comments_parent (note_id, parent_comment_id, commented_at, id),
    KEY ix_xhs_comments_user (user_id, commented_at DESC, id),
    KEY ix_xhs_comments_batch (crawl_batch_no),
    KEY ix_xhs_comments_download (download_status, last_crawled_at, id),
    KEY ix_xhs_comments_review (review_status, ingested_at, id),
    KEY ix_xhs_comments_source_status (source_status, last_crawled_at, id),
    CONSTRAINT fk_xhs_comments_note FOREIGN KEY (note_id) REFERENCES xhs_posts (note_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_xhs_comments_level CHECK (comment_level >= 1),
    CONSTRAINT ck_xhs_comments_download_status CHECK (download_status IN (0, 1, 2, 3, 4)),
    CONSTRAINT ck_xhs_comments_review_status CHECK (review_status IN (0, 1, 2, 3)),
    CONSTRAINT ck_xhs_comments_source_status CHECK (source_status IN (0, 1, 2, 3))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='小红书评论表，保存评论快照、回复关系及独立对接状态';

-- 视图：v_xhs_posts_export（严格对应需求中的10个帖子字段）
CREATE OR REPLACE
    ALGORITHM = MERGE
    SQL SECURITY INVOKER
VIEW v_xhs_posts_export (
    `笔记ID`, `标题`, `内容`, `作者`, `分享链接`,
    `点赞数`, `收藏数`, `评论数`, `发布时间`, `入库时间`
) AS
SELECT
    note_id,
    title,
    content,
    author_name,
    share_url,
    like_count,
    favorite_count,
    comment_count,
    published_at,
    ingested_at
FROM xhs_posts;

-- 视图：v_xhs_comments_export（严格对应需求中的11个评论字段）
CREATE OR REPLACE
    ALGORITHM = MERGE
    SQL SECURITY INVOKER
VIEW v_xhs_comments_export (
    `笔记ID`, `笔记标题`, `评论ID`, `评论层级`, `评论内容`,
    `用户ID`, `用户昵称`, `点赞数`, `评论时间`, `IP属地`, `父评论ID`
) AS
SELECT
    note_id,
    note_title,
    comment_id,
    comment_level,
    comment_content,
    user_id,
    user_name,
    like_count,
    commented_at,
    ip_location,
    parent_comment_id
FROM xhs_comments;
