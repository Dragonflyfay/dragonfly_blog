package com.dragonfly.controller;

/**
 * 描述：找回密码控制类
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/9/15 15:22
 */

import com.dragonfly.pojo.Result;
import com.dragonfly.service.UserService;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import lombok.Data;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 找回密码
 */
@RestController
@RequestMapping("/user/password")
@Validated
public class PasswordResetController {
    @Autowired
    private UserService userService;
    /**
     * 1. 发送验证码到邮箱
     * POST /user/password/send-code
     */
    @PostMapping("/send-code")
    public Result sendCode(@RequestBody @Validated SendCodeRequest req) {
        userService.sendResetCode(req.getEmail());
        return Result.success();
    }
    /**
     * 2. 校验验证码 + 重置密码
     * POST /user/password/reset
     */
    @PostMapping("/reset")
    public Result resetPassword(@RequestBody @Validated ResetPwdRequest req) {
        if (!req.getNewPassword().equals(req.getConfirmPassword())) {
            return Result.error("两次输入的密码不一致");
        }
        userService.resetPasswordByEmail(req.getEmail(), req.getCode(), req.getNewPassword());
        return Result.success();
    }
    // ============ 请求体 ============

    @Data
    public static class SendCodeRequest {
        @NotBlank(message = "邮箱不能为空")
        @Email(message = "邮箱格式不正确")
        private String email;
    }

    @Data
    public static class ResetPwdRequest {
        @NotBlank(message = "邮箱不能为空")
        @Email(message = "邮箱格式不正确")
        private String email;

        @NotBlank(message = "验证码不能为空")
        @Pattern(regexp = "^\\d{6}$", message = "验证码必须是6位数字")
        private String code;

        @NotBlank(message = "新密码不能为空")
        @Pattern(regexp = "^\\S{5,16}$", message = "密码长度为5-16位非空字符")
        private String newPassword;

        @NotBlank(message = "确认密码不能为空")
        private String confirmPassword;
    }

}
