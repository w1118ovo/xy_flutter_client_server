import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'SPUtil.dart';

class XyDrawer extends StatefulWidget {
  const XyDrawer({super.key});

  @override
  State<XyDrawer> createState() => _XyDrawerState();
}

class _XyDrawerState extends State<XyDrawer> {
  File? _avatarFile;
  File? _wallpaperFile;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    _loadWallpaper();
  }

  Future<void> _loadAvatar() async {
    final dir = await getApplicationDocumentsDirectory();
    final avatarPath = '${dir.path}/avatar.png';
    final avatarFile = File(avatarPath);
    if (await avatarFile.exists()) {
      setState(() => _avatarFile = avatarFile);
    }
  }

  Future<void> _loadWallpaper() async {
    final dir = await getApplicationDocumentsDirectory();
    final wallpaperPath = '${dir.path}/wallpaper.png';
    final wallpaperFile = File(wallpaperPath);
    if (await wallpaperFile.exists()) {
      setState(() => _wallpaperFile = wallpaperFile);
    }
  }

  Future<File?> _cropOnWindows(String sourcePath) async {
    try {
      final bytes = await File(sourcePath).readAsBytes();
      final image = img.decodeImage(bytes);
      if (image == null) return null;

      final cropSize = image.width < image.height ? image.width : image.height;
      final x = (image.width - cropSize) ~/ 2;
      final y = (image.height - cropSize) ~/ 2;

      final croppedImage = img.copyCrop(
        image,
        x: x,
        y: y,
        width: cropSize,
        height: cropSize,
      );

      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/windows_cropped.png');
      await tempFile.writeAsBytes(img.encodePng(croppedImage));
      return tempFile;
    } catch (e) {
      debugPrint('Windows 裁剪异常：$e');
      return null;
    }
  }

  Future<void> _selectAndCropImage({required bool isAvatar}) async {
    try {
      final XFile? pickedFile = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(label: 'images', extensions: ['jpg', 'jpeg', 'png']),
        ],
      );
      if (pickedFile == null) return;

      File? croppedResult;
      if (Platform.isWindows) {
        croppedResult = await _cropOnWindows(pickedFile.path);
      } else {
        final CroppedFile? croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
          compressFormat: ImageCompressFormat.png,
          compressQuality: 100,
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: isAvatar ? '裁剪头像' : '裁剪壁纸',
              toolbarColor: Colors.white,
              toolbarWidgetColor: Colors.green,
              lockAspectRatio: true,
            ),
            IOSUiSettings(
              title: isAvatar ? '裁剪头像' : '裁剪壁纸',
              aspectRatioLockEnabled: true,
            ),
          ],
        );
        if (croppedFile != null) croppedResult = File(croppedFile.path);
      }

      if (croppedResult != null) {
        if (Platform.isWindows && isAvatar) {
          await _showPreviewDialog(croppedResult, isAvatar: true);
        } else if (Platform.isWindows && !isAvatar) {
          await _showPreviewDialog(croppedResult, isAvatar: false);
        } else {
          await _saveImage(croppedResult, isAvatar: isAvatar);
        }
      }
    } catch (e) {
      debugPrint('处理出错：$e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('处理失败：$e')));
    }
  }

  Future<void> _showPreviewDialog(
    File croppedFile, {
    required bool isAvatar,
  }) async {
    final title = isAvatar ? '裁剪预览' : '壁纸裁剪预览';
    final confirmText = isAvatar ? '确认头像' : '确认壁纸';
    final imageWidget = Image.file(
      croppedFile,
      width: isAvatar ? 200 : 300,
      height: isAvatar ? 200 : 150,
      fit: BoxFit.cover,
    );

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            imageWidget,
            const SizedBox(height: 16),
            Text('确认使用此${isAvatar ? '头像' : '壁纸'}？'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              await _saveImage(croppedFile, isAvatar: isAvatar);
              Navigator.pop(context);
            },
            child: Text('确认$confirmText'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveImage(File file, {required bool isAvatar}) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/${isAvatar ? "avatar.png" : "wallpaper.png"}';

    final oldFile = File(path);
    if (await oldFile.exists()) await oldFile.delete();

    final savedFile = await file.copy(path);
    setState(() {
      if (isAvatar) {
        _avatarFile = savedFile;
      } else {
        _wallpaperFile = savedFile;
      }
    });

    imageCache.clear();
    imageCache.clearLiveImages();
  }

  Widget buildDrawerItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(leading: Icon(icon), title: Text(title), onTap: onTap);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Stack(
        children: [
          Column(
            children: [
              GestureDetector(
                onDoubleTap: () => _selectAndCropImage(isAvatar: false),
                child: Container(
                  width: double.infinity,
                  height: 160,
                  decoration: BoxDecoration(
                    image: _wallpaperFile != null
                        ? DecorationImage(
                            image: FileImage(_wallpaperFile!),
                            fit: BoxFit.cover,
                          )
                        : null,
                    color: Colors.grey[400],
                  ),
                  child: _wallpaperFile == null
                      ? const Center(
                          child: Icon(
                            Icons.wallpaper,
                            color: Colors.white70,
                            size: 40,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 80),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    buildDrawerItem(Icons.home, '主页', () {}),
                    buildDrawerItem(Icons.settings, '设置', () {}),
                    buildDrawerItem(Icons.info_outline, '关于', () {}),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            top: 120,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onDoubleTap: () => _selectAndCropImage(isAvatar: true),
                    child: CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.grey[300],
                      child: _avatarFile == null
                          ? const Icon(
                              Icons.add_a_photo,
                              size: 24,
                              color: Colors.white70,
                            )
                          : ClipOval(
                              child: Image.file(
                                _avatarFile!,
                                key: ValueKey(
                                  DateTime.now().millisecondsSinceEpoch,
                                ),
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: EditableUserInfo()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EditableUserInfo extends StatefulWidget {
  const EditableUserInfo({super.key});

  @override
  State<EditableUserInfo> createState() => _EditableUserInfoState();
}

class _EditableUserInfoState extends State<EditableUserInfo> {
  String _username = '向夜';
  String _email = 'xy@example.com';
  String? _editingField; // null: 不编辑；'name': 编辑用户名；'email': 编辑邮箱
  final TextEditingController _controller = TextEditingController();
  final FocusNode _editFocusNode = FocusNode(); // 焦点节点

  @override
  void initState() {
    super.initState();
    // 组件构建后读取 SP 数据
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
    // 兼容版：监听焦点变化（替代 onLostFocus）
    _editFocusNode.addListener(_onFocusChanged);
  }

  // 焦点变化回调：失去焦点时保存
  void _onFocusChanged() {
    if (!_editFocusNode.hasFocus && _editingField != null) {
      _saveEditing();
    }
  }

  Future<void> _loadData() async {
    final username = SPUtil.getUsername();
    final email = SPUtil.getEmail();
    setState(() {
      if (username.isNotEmpty) _username = username;
      if (email.isNotEmpty) _email = email;
    });
  }

  void _startEditing(String field) {
    setState(() {
      _editingField = field;
      _controller.text = field == 'name' ? _username : _email;
    });
    // 延迟请求焦点（确保输入框已构建）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_editFocusNode);
    });
  }

  Future<void> _saveEditing() async {
    if (_editingField == null) return;

    final newValue = _controller.text.trim();
    if (newValue.isEmpty) {
      setState(() => _editingField = null);
      return;
    }

    if (_editingField == 'name') {
      if (newValue != _username) {
        _username = newValue;
        await SPUtil.saveUsername(newValue);
      }
    } else if (_editingField == 'email') {
      // 邮箱格式校验
      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(newValue)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请输入有效的邮箱')));
        // 格式错误时重新获取焦点
        WidgetsBinding.instance.addPostFrameCallback((_) {
          FocusScope.of(context).requestFocus(_editFocusNode);
        });
        return;
      }
      if (newValue != _email) {
        _email = newValue;
        await SPUtil.saveEmail(newValue);
      }
    }

    setState(() => _editingField = null);
  }

  void _cancelEditing() {
    setState(() => _editingField = null);
    _editFocusNode.unfocus(); // 取消焦点
  }

  @override
  Widget build(BuildContext context) {
    // 明确宽度约束，解决布局警告
    return SizedBox(
      width: MediaQuery.of(context).size.width - 40, // 左右留 20 间距
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoItem(
            value: _username,
            isEditing: _editingField == 'name',
            onDoubleTap: () => _startEditing('name'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            hintText: '请输入用户名',
          ),
          const SizedBox(height: 5),
          _buildInfoItem(
            value: _email,
            isEditing: _editingField == 'email',
            onDoubleTap: () => _startEditing('email'),
            style: const TextStyle(fontSize: 14, color: Colors.grey),
            hintText: '请输入邮箱',
            keyboardType: TextInputType.emailAddress,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required String value,
    required bool isEditing,
    required VoidCallback onDoubleTap,
    required TextStyle style,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
  }) {
    if (isEditing) {
      return PopScope(
        canPop: false,
        // 按返回键取消编辑
        onPopInvokedWithResult: (bool didPop, Object? result) {
          // 执行取消编辑操作
          _cancelEditing();
          // didPop 为 false 表示本次返回被阻止（因 canPop 为 false）
        },
        child: TextField(
          controller: _controller,
          focusNode: _editFocusNode,
          style: style,
          keyboardType: keyboardType,
          autofocus: true,
          decoration: InputDecoration(
            border: InputBorder.none,
            isDense: true, // 减少默认高度
            contentPadding: EdgeInsets.zero, // 清除默认内边距
            hintText: hintText, // 提示文字（正确位置）
            hintStyle: style.copyWith(
              color: Colors.grey[400], // 提示文字颜色更淡
            ),
          ),
          onSubmitted: (_) => _saveEditing(), // 回车保存
        ),
      );
    } else {
      return GestureDetector(
        onDoubleTap: onDoubleTap,
        child: Text(value, style: style),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _editFocusNode.removeListener(_onFocusChanged); // 移除焦点监听器（避免内存泄漏）
    _editFocusNode.dispose();
    super.dispose();
  }
}
