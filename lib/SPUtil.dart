import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences 工具类，封装数据存储、读取、删除等操作
class SPUtil {
  // 单例实例
  static SPUtil? _instance;
  // SharedPreferences 实例（确保非空，通过初始化保证）
  static SharedPreferences? _prefs;

  // 工厂构造函数，确保单例
  factory SPUtil() => _instance ??= SPUtil._internal();

  // 私有构造函数（禁止外部直接实例化）
  SPUtil._internal();

  /// 初始化 SharedPreferences（必须在使用前调用，建议在 app 启动时初始化）
  static Future<void> init() async {
    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }
  }

  /// 确保初始化完成（如果在不确定是否初始化的场景下使用，可先调用此方法）
  static Future<void> ensureInitialized() async {
    if (_prefs == null) {
      await init();
    }
  }

  // -------------------------- 存储键定义（统一管理，避免硬编码）--------------------------
  static const String _usernameKey = 'user_name'; // 用户名
  static const String _emailKey = 'email_address'; // 邮箱地址（修正命名规范，与其他键保持一致）
  static const String _userAgeKey = 'user_age'; // 用户年龄

  // -------------------------- 业务相关方法（用户信息）--------------------------

  /// 存储用户名
  static Future<bool> saveUsername(String username) async {
    await ensureInitialized();
    return _prefs!.setString(_usernameKey, username);
  }

  /// 获取用户名（默认返回空字符串，避免 null 处理）
  static String getUsername() {
    return _prefs?.getString(_usernameKey) ?? '';
  }

  /// 存储用户年龄
  static Future<bool> saveUserAge(int age) async {
    await ensureInitialized();
    return _prefs!.setInt(_userAgeKey, age);
  }

  /// 获取用户年龄（默认返回 0，避免 null 处理）
  static int getUserAge() {
    return _prefs?.getInt(_userAgeKey) ?? 0;
  }

  /// 存储邮箱
  static Future<bool> saveEmail(String email) async {
    await ensureInitialized();
    return _prefs!.setString(_emailKey, email);
  }

  /// 获取邮箱（默认返回空字符串，避免 null 处理）
  static String getEmail() {
    return _prefs?.getString(_emailKey) ?? '';
  }

  // -------------------------- 通用操作方法 --------------------------

  /// 存储字符串
  static Future<bool> saveString(String key, String value) async {
    await ensureInitialized();
    return _prefs!.setString(key, value);
  }

  /// 获取字符串（默认返回空字符串）
  static String getString(String key) {
    return _prefs?.getString(key) ?? '';
  }

  /// 存储整数
  static Future<bool> saveInt(String key, int value) async {
    await ensureInitialized();
    return _prefs!.setInt(key, value);
  }

  /// 获取整数（默认返回 0）
  static int getInt(String key) {
    return _prefs?.getInt(key) ?? 0;
  }

  /// 删除某个键的数据
  static Future<bool> remove(String key) async {
    await ensureInitialized();
    return _prefs!.remove(key);
  }

  /// 清空所有数据
  static Future<bool> clear() async {
    await ensureInitialized();
    return _prefs!.clear();
  }

  /// 判断是否包含某个键
  static bool containsKey(String key) {
    return _prefs?.containsKey(key) ?? false;
  }
}