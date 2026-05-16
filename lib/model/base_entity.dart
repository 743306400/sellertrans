/// 通用 API 响应实体（如果后期加后端）
class BaseModelEntity {
  String? code;
  String? desc;
  dynamic data;

  BaseModelEntity({this.code, this.desc, this.data});
}
