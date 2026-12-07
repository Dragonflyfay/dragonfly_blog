package com.dragonfly.service;

import com.dragonfly.pojo.User;

/**
 * 描述：
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/3/29 16:12
 */


public interface UserService {
    //根据用户名查询用户
    User findByUserName(String username);

    void register(String username, String password);

    //修改用户信息
    void update(User user);

    //修改用户头像
    void updateAvatar(String avatarUrl);

    //更新密码
    void updatePwd(String newPwd);

    //更新用户角色
    void updateRole(Integer userId,String role);
    /**
     * 按用户 ID 直接更新密码（用于 MD5 → BCrypt 平滑迁移）
     */
    void updatePwdById(Integer userId, String encodedPassword);
    // 在现有接口基础上加：
    void sendResetCode(String email);

    void resetPasswordByEmail(String email, String code, String newPassword);

    //查询用户列表（管理员）
    java.util.List<User> list();

    //查询精简用户列表（登录用户）
    java.util.List<User> listBrief();
}
