-- 092: 同一榜单数据源中的榜单只能创建一个虚拟库。
-- 建库与绑定由应用事务原子完成；唯一索引作为并发请求的最终一致性保护。
CREATE UNIQUE INDEX IF NOT EXISTS uq_platform_library_bindings_connector_list
  ON platform_library_bindings(connector_id, list_key);
