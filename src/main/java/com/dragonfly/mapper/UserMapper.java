package com.dragonfly.mapper;

import com.dragonfly.pojo.User;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import java.time.LocalDate;

/**
 * 描述：
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/3/29 16:13
 *
 */
@Mapper
public interface UserMapper {
    //根据用户名查询用户
    @Select("select * from user where username=#{username}")
    User findByUserName(String username);
    // 根据邮箱查询用户
    @Select("SELECT * FROM user WHERE email = #{email} LIMIT 1")
    User findByEmail(@Param("email") String email);

    @Insert("insert into user(username,password,role,create_time,update_time)" +
            " values (#{username},#{password},'user',now(),now())")
    void add(String username, String password);

    @Update("update user set nickname=#{nickname},email=#{email},update_time=now() where id=#{id}")
    void update(User user);

    @Update("update user set user_pic=#{avatarUrl},update_time=now() where id=#{id}")
    void updateAvatar(@Param("avatarUrl") String avatarUrl, @Param("id") Integer id);

    @Update("update user set password=#{md5String},update_time=now() where id=#{id}")
    void updatePwd(@Param("md5String") String encodedPassword, @Param("id") Integer id);

    //更新用户角色
    @Update("update user set role=#{role},update_time=now() where id=#{id}")
    void updateRole(@Param("id") Integer id, @Param("role") String role);
    // 查询所有用户
    @Select("SELECT * FROM user")
    java.util.List<User> list();

    // 登录用户可见的精简用户信息（不返回邮箱、生日、登录 IP 等敏感字段）
    @Select("SELECT id, username, nickname, user_pic FROM user")
    java.util.List<User> listBrief();

    // 增加粉丝数
    @Update("UPDATE user SET followers_count = followers_count + 1 WHERE id = #{userId}")
    void incrementFollowersCount(Integer userId);

    // 减少粉丝数
    @Update("UPDATE user SET followers_count = GREATEST(followers_count - 1, 0) WHERE id = #{userId}")
    void decrementFollowersCount(Integer userId);

    // 增加关注数
    @Update("UPDATE user SET following_count = following_count + 1 WHERE id = #{userId}")
    void incrementFollowingCount(Integer userId);

    // 减少关注数
    @Update("UPDATE user SET following_count = GREATEST(following_count - 1, 0) WHERE id = #{userId}")
    void decrementFollowingCount(Integer userId);

    // 统计所有用户
    @Select("SELECT COUNT(*) FROM user")
    int countAll();

    // 按日期统计注册用户数
    @Select("SELECT COUNT(*) FROM user WHERE DATE(create_time) = #{date}")
    int countByDate(@Param("date") LocalDate date);

    // 统计活跃用户（最近N天有操作）
    @Select("SELECT COUNT(DISTINCT user_id) FROM note_view WHERE view_time > DATE_SUB(NOW(), INTERVAL #{days} DAY)")
    int countActiveUsers(@Param("days") int days);
}
