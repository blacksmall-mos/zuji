/// 是否启用云同步入口。
///
/// 客户本地版默认关闭：「我的」页只展示本地存储说明，数据保存在本机。
/// 将来接入多用户云服务后，可在构建时通过
/// `--dart-define=ZUJI_CLOUD_SYNC=true` 重新打开云同步入口。
const bool kCloudSyncEnabled = bool.fromEnvironment('ZUJI_CLOUD_SYNC');
