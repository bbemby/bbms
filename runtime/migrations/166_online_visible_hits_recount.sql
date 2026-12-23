-- 165 新增的按类型条数默认是 0：已建好的范围全部回到「未建好」，重建时一并写入条数，
-- 在此之前读路径走原 SQL，不会返回 0 条。
UPDATE online_visible_scopes SET built_seq = 0;
