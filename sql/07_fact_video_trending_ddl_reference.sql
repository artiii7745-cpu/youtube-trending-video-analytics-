-- 07_fact_video_trending_ddl_reference.sql
-- Exact structural reference transcribed from the user's MySQL Workbench
-- SHOW CREATE TABLE output. The table already exists in the database.
-- Reference only: do not execute as a replacement for the live table.

CREATE TABLE `fact_video_trending` (
  `fact_id` bigint NOT NULL AUTO_INCREMENT,
  `country_code` char(2) NOT NULL,
  `video_id` varchar(50) NOT NULL,
  `channel_key` int DEFAULT NULL,
  `category_id` int DEFAULT NULL,
  `trending_date` date NOT NULL,
  `views` bigint DEFAULT NULL,
  `likes` bigint DEFAULT NULL,
  `dislikes` bigint DEFAULT NULL,
  `comment_count` bigint DEFAULT NULL,
  `comments_disabled` tinyint(1) DEFAULT NULL,
  `ratings_disabled` tinyint(1) DEFAULT NULL,
  `video_error_or_removed` tinyint(1) DEFAULT NULL,
  PRIMARY KEY (`fact_id`),
  UNIQUE KEY `uq_video_trending` (`country_code`,`video_id`,`trending_date`),
  KEY `fk_fact_category` (`country_code`,`category_id`),
  KEY `idx_trending_date` (`trending_date`),
  KEY `idx_video_id` (`video_id`),
  KEY `idx_channel_key` (`channel_key`),
  CONSTRAINT `fk_fact_category` FOREIGN KEY (`country_code`, `category_id`) REFERENCES `dim_category` (`country_code`, `category_id`),
  CONSTRAINT `fk_fact_channel` FOREIGN KEY (`channel_key`) REFERENCES `dim_channel` (`channel_key`),
  CONSTRAINT `fk_fact_country` FOREIGN KEY (`country_code`) REFERENCES `dim_country` (`country_code`),
  CONSTRAINT `fk_fact_video` FOREIGN KEY (`video_id`) REFERENCES `dim_video` (`video_id`)
) ENGINE=InnoDB AUTO_INCREMENT=360586 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
