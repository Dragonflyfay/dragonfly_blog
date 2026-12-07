package com.dragonfly.controller;

import com.dragonfly.anno.LogOperation;
import com.dragonfly.anno.RequireRole;
import com.dragonfly.pojo.Result;
import com.dragonfly.pojo.User;
import com.dragonfly.service.UserService;
import com.dragonfly.utils.JwtUtil;
import com.dragonfly.utils.Md5Utils;
import com.dragonfly.utils.PasswordUtils;
import com.dragonfly.utils.ThreadLocalUtil;
import jakarta.validation.constraints.Pattern;
import org.hibernate.validator.constraints.URL;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.ValueOperations;
import org.springframework.util.StringUtils;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.TimeUnit;

/**
 * 描述：
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/3/29 16:08
 */
@RestController
@RequestMapping("/user")
@Validated
public class UserController {
    //注入对象
    @Autowired
    private UserService userService;
    @Autowired
    private StringRedisTemplate stringRedisTemplate;
    @Autowired
    private JwtUtil jwtUtil;

    @PostMapping("/register")
    //用Spring Validation注解对参数进行校验，要求用户名和密码必须是1-15位的非空字符串
    public Result register(@Pattern(regexp = "^\\S{1,15}$") String username, @Pattern(regexp = "^\\S{5,16}$") String password) {
        //查询用户
        User u = userService.findByUserName(username);
        //判断
        if (u == null) {
            // 没有查询到用户，说明用户名可用，执行注册
            userService.register(username, password);
            return Result.success();
        } else {
            //查询到用户，说明用户名已被占用，返回错误结果
            return Result.error("用户名已被占用");
        }


        //注册
    }

    @PostMapping("/login")
    public Result<String> login(
            @Pattern(regexp = "^\\S{1,15}$") String username,
            @Pattern(regexp = "^\\S{5,16}$") String password) {

        User loginUser = userService.findByUserName(username);
        if (loginUser == null) {
            return Result.error("用户名错误");
        }

        String storedPassword = loginUser.getPassword();
        boolean passwordOk;

        if (PasswordUtils.isBcrypt(storedPassword)) {
            // 新用户：BCrypt 校验
            passwordOk = PasswordUtils.matches(password, storedPassword);
        } else {
            // 老用户：MD5 校验（兼容存量数据）
            passwordOk = md5LegacyCheck(password, storedPassword);

            // 校验通过后自动升级为 BCrypt（平滑迁移）
            if (passwordOk) {
                String upgraded = PasswordUtils.encode(password);
                userService.updatePwdById(loginUser.getId(), upgraded);
            }
        }

        if (!passwordOk) {
            return Result.error("密码错误");
        }

        // 生成 JWT
        Map<String, Object> claims = new HashMap<>();
        claims.put("id", loginUser.getId());
        claims.put("username", loginUser.getUsername());
        claims.put("role", loginUser.getRole());
        String token = jwtUtil.genToken(claims);

        // token 存 Redis（12 小时）
        ValueOperations<String, String> operations = stringRedisTemplate.opsForValue();
        operations.set(token, token, 12, TimeUnit.HOURS);

        return Result.success(token);
    }
    private boolean md5LegacyCheck(String rawPassword, String storedMd5) {
        try {
            java.security.MessageDigest md = java.security.MessageDigest.getInstance("MD5");
            byte[] digest = md.digest(rawPassword.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            for (byte b : digest) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString().equalsIgnoreCase(storedMd5);
        } catch (Exception e) {
            return false;
        }
    }

    @GetMapping("/userInfo")
    public Result<User> userInfo(/*@RequestHeader(name="Authorization") String token*/) {
        //根据用户名查询用户
        /*Map<String,Object> map=JwtUtil.parseToken(token);
        String username = (String)map.get("username");*/
        Map<String, Object> map = ThreadLocalUtil.get();
        String username = (String) map.get("username");
        User user = userService.findByUserName(username);
        return Result.success(user);


    }

    @PutMapping("/update")
    public Result update(@RequestBody @Validated User user) {//@RequestBody注解将请求体中的JSON数据映射为User对象

        // 越权修复：强制用当前登录用户 ID，忽略前端传的 id
        Map<String, Object> map = ThreadLocalUtil.get();
        Integer currentUserId = (Integer) map.get("id");

        // 字段白名单：只允许更新 nickname 和 email
        User safeUser = new User();
        safeUser.setId(currentUserId);
        safeUser.setNickname(user.getNickname());
        safeUser.setEmail(user.getEmail());

        userService.update(safeUser);
        return Result.success();
    }

    @PutMapping("/updateAvatar")
    public Result updateAvatar(@RequestParam @URL String avatarUrl) {
        //校验头像URL必须是一个有效的URL地址
        userService.updateAvatar(avatarUrl);
        return Result.success();
    }


    @PatchMapping("/updatePwd")
    public Result updatePwd(@RequestBody Map<String, String> params,@RequestHeader("Authorization") String token) {
        //1.校验参数
        String oldPwd = params.get("old_pwd");
        String newPwd = params.get("new_pwd");
        String rePwd = params.get("re_pwd");
        if (!StringUtils.hasLength(oldPwd) || !StringUtils.hasLength(newPwd) || !StringUtils.hasLength(rePwd)) {
            return Result.error("缺少必要的参数");
        }

        //原密码是否正确
        //调用userService根据用户名拿到原密码，载荷old_pwd对比
        Map<String, Object> map = ThreadLocalUtil.get();
        String username = (String) map.get("username");
        User loginUser = userService.findByUserName(username);
        String stored = loginUser.getPassword();
        boolean oldOk = PasswordUtils.isBcrypt(stored)
                ? PasswordUtils.matches(oldPwd, stored)
                : Md5Utils.getMD5String(oldPwd).equals(stored);

        if (!oldOk) {
            return Result.error("原密码填写不正确");
        }
        //新密码和确认密码是否一致
        if (!newPwd.equals(rePwd)) {
            return Result.error("新密码和确认密码不一致");
        }
        //2.调用Service完成密码更新
        userService.updatePwd(newPwd);
        //更新密码成功之后，要删除对应的token
        ValueOperations<String, String> operations = stringRedisTemplate.opsForValue();
        operations.getOperations().delete(token);
        return Result.success();

    }

    @RequireRole("admin")
    @GetMapping("/list")
    public Result<java.util.List<User>> list() {
        java.util.List<User> users = userService.list();
        return Result.success(users);
    }

    // 登录用户可见的精简用户信息，用于发现页展示作者
    @GetMapping("/brief/list")
    public Result<java.util.List<User>> briefList() {
        return Result.success(userService.listBrief());
    }

    @RequireRole("super_admin")
    @LogOperation(module = "用户管理", action = "修改角色", detail = "修改用户角色")
    @PutMapping("/updateRole")
    public Result updateRole(@RequestBody Map<String,Object> params){
        Integer userId = (Integer)params.get("userId");
        String role = (String)params.get("role");

        if(userId==null||role==null){
            return Result.error("缺少必要的参数");
        }
        String normalizedRole = role.toLowerCase();
        if(!normalizedRole.equals("admin") && !normalizedRole.equals("user") && !normalizedRole.equals("super_admin")){
            return Result.error("角色参数不合法");
        }

        userService.updateRole(userId, normalizedRole);
        return Result.success();





    }
}

