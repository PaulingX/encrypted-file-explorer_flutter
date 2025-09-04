import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';

/// AES-256加密解密服务
class EncryptionService {
  static const int _saltLength = 16; // 128 bits
  static const int _ivLength = 16; // 128 bits
  static const String _encryptedExtension = '.encrypted';

  /// 从密码生成密钥
  static Uint8List _deriveKey(String password, Uint8List salt) {
    final passwordBytes = utf8.encode(password);
    final digest = sha256.convert([...passwordBytes, ...salt]);
    return Uint8List.fromList(digest.bytes);
  }

  /// 生成随机盐值
  static Uint8List _generateSalt() {
    final random = Random.secure();
    return Uint8List.fromList(
        List.generate(_saltLength, (index) => random.nextInt(256)));
  }

  /// 生成随机IV
  static Uint8List _generateIV() {
    final random = Random.secure();
    return Uint8List.fromList(
        List.generate(_ivLength, (index) => random.nextInt(256)));
  }

  /// 加密数据
  static Uint8List encryptData(Uint8List data, String password) {
    try {
      // 生成盐值和IV
      final salt = _generateSalt();
      final iv = _generateIV();

      // 派生密钥
      final key = _deriveKey(password, salt);

      // 创建加密器
      final encrypter = Encrypter(AES(Key(key)));
      final encrypted = encrypter.encryptBytes(data, iv: IV(iv));

      // 组合结果：盐值 + IV + 加密数据
      final result = BytesBuilder();
      result.add(salt);
      result.add(iv);
      result.add(encrypted.bytes);

      return result.toBytes();
    } catch (e) {
      throw Exception('加密失败: $e');
    }
  }

  /// 解密数据
  static Uint8List decryptData(Uint8List encryptedData, String password) {
    try {
      if (encryptedData.length < _saltLength + _ivLength) {
        throw Exception('加密数据格式无效');
      }

      // 提取盐值、IV和加密数据
      final salt = encryptedData.sublist(0, _saltLength);
      final iv = encryptedData.sublist(_saltLength, _saltLength + _ivLength);
      final ciphertext = encryptedData.sublist(_saltLength + _ivLength);

      // 派生密钥
      final key = _deriveKey(password, salt);

      // 创建解密器
      final encrypter = Encrypter(AES(Key(key)));
      final encrypted = Encrypted(ciphertext);

      // 解密数据
      final decrypted = encrypter.decryptBytes(encrypted, iv: IV(iv));
      return Uint8List.fromList(decrypted);
    } catch (e) {
      throw Exception('解密失败: $e');
    }
  }

  /// 加密文件名
  static String encryptFileName(String fileName, String password) {
    try {
      final data = utf8.encode(fileName);
      final encrypted = encryptData(Uint8List.fromList(data), password);
      final base64Encoded = base64.encode(encrypted);

      // 替换文件系统不支持的字符
      final safeEncoded = base64Encoded
          .replaceAll('/', '_')
          .replaceAll('+', '-')
          .replaceAll('=', '');

      return safeEncoded + _encryptedExtension;
    } catch (e) {
      throw Exception('文件名加密失败: $e');
    }
  }

  /// 解密文件名
  static String decryptFileName(String encryptedFileName, String password) {
    try {
      // 移除加密扩展名
      if (!encryptedFileName.endsWith(_encryptedExtension)) {
        throw Exception('文件名格式无效');
      }

      final base64Part = encryptedFileName.substring(
          0, encryptedFileName.length - _encryptedExtension.length);

      // 恢复base64字符
      final restored = base64Part.replaceAll('_', '/').replaceAll('-', '+');

      // 补齐padding
      final paddingLength = (4 - (restored.length % 4)) % 4;
      final paddedBase64 = restored + ('=' * paddingLength);

      final encrypted = base64.decode(paddedBase64);
      final decrypted = decryptData(Uint8List.fromList(encrypted), password);

      return utf8.decode(decrypted);
    } catch (e) {
      throw Exception('文件名解密失败: $e');
    }
  }

  /// 验证密码是否正确（通过尝试解密一个测试字符串）
  static bool validatePassword(String encryptedData, String password) {
    try {
      final testData = base64.decode(encryptedData);
      decryptData(Uint8List.fromList(testData), password);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// 生成密码验证数据
  static String generatePasswordVerification(String password) {
    const testString = 'password_verification_test';
    final testData = utf8.encode(testString);
    final encrypted = encryptData(Uint8List.fromList(testData), password);
    return base64.encode(encrypted);
  }

  /// 检查文件是否被加密
  static bool isEncryptedFile(String fileName) {
    return fileName.endsWith(_encryptedExtension);
  }

  /// 获取原始文件名（移除加密扩展名）
  static String getOriginalFileName(String encryptedFileName) {
    if (isEncryptedFile(encryptedFileName)) {
      return encryptedFileName.substring(
          0, encryptedFileName.length - _encryptedExtension.length);
    }
    return encryptedFileName;
  }

  /// 计算数据的哈希值（用于完整性校验）
  static String calculateHash(Uint8List data) {
    final digest = sha256.convert(data);
    return digest.toString();
  }

  /// 生成强密码
  static String generateSecurePassword({int length = 16}) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*()';
    final random = Random.secure();
    return List.generate(length, (index) => chars[random.nextInt(chars.length)])
        .join();
  }

  /// 评估密码强度
  static PasswordStrength evaluatePasswordStrength(String password) {
    if (password.isEmpty) return PasswordStrength.veryWeak;

    int score = 0;

    // 长度评分
    if (password.length >= 8) score += 1;
    if (password.length >= 12) score += 1;
    if (password.length >= 16) score += 1;

    // 字符类型评分
    if (RegExp(r'[a-z]').hasMatch(password)) score += 1;
    if (RegExp(r'[A-Z]').hasMatch(password)) score += 1;
    if (RegExp(r'[0-9]').hasMatch(password)) score += 1;
    if (RegExp(r'[!@#\$%^&*(),.?\":{}|<>]').hasMatch(password)) score += 1;

    // 复杂性评分
    if (password.length > 12 &&
        RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#\$%^&*])')
            .hasMatch(password)) {
      score += 1;
    }

    if (score <= 2) return PasswordStrength.veryWeak;
    if (score <= 4) return PasswordStrength.weak;
    if (score <= 6) return PasswordStrength.medium;
    if (score <= 7) return PasswordStrength.strong;
    return PasswordStrength.veryStrong;
  }
}

/// 密码强度枚举
enum PasswordStrength {
  veryWeak,
  weak,
  medium,
  strong,
  veryStrong,
}
