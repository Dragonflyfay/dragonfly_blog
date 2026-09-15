package com.dragonfly.utils;

import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

/**
 * 密码加密工具：BCrypt 自带盐，不可逆
 *
 * @author 蜻蜓大王
 * @date 2026/9/15
 */
public class PasswordUtils {

    // cost = 10，兼顾安全与性能（范围 4~31，每 +1 耗时翻倍）
    private static final BCryptPasswordEncoder ENCODER = new BCryptPasswordEncoder(10);

    /**
     * 加密
     */
    public static String encode(String rawPassword) {
        if (rawPassword == null || rawPassword.isEmpty()) {
            throw new IllegalArgumentException("密码不能为空");
        }
        return ENCODER.encode(rawPassword);
    }

    /**
     * 校验：明文 vs BCrypt 哈希
     */
    public static boolean matches(String rawPassword, String encodedPassword) {
        if (rawPassword == null || encodedPassword == null) {
            return false;
        }
        try {
            return ENCODER.matches(rawPassword, encodedPassword);
        } catch (Exception e) {
            // 非法哈希格式会抛异常，视为校验失败
            return false;
        }
    }

    /**
     * 判断是否已经是 BCrypt 哈希（用于平滑迁移）
     * BCrypt 哈希固定以 $2a$ / $2b$ / $2y$ 开头
     */
    public static boolean isBcrypt(String password) {
        return password != null &&
                (password.startsWith("$2a$") ||
                        password.startsWith("$2b$") ||
                        password.startsWith("$2y$"));
    }
}