package com.dragonfly.utils;

import jakarta.mail.internet.MimeMessage;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Component;

/**
 * 描述：发邮件
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/9/15 14:17
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class EmailUtils {
    private final JavaMailSender mailSender;

    @Value("${spring.mail.username}")
    private String from;

    /**
     * 发送 HTML 邮件
     *
     * @param to          收件人
     * @param subject     主题
     * @param htmlContent HTML 内容
     */
    public void sendHtml(String to,String subject,String htmlContent){

        try {
            MimeMessage message = mailSender.createMimeMessage();
            MimeMessageHelper helper = new MimeMessageHelper(message, true, "UTF-8");

            helper.setFrom(from, "Dragonfly 笔记");  // 显示发件人昵称 personal: 发件人昵称
            helper.setTo(to);
            helper.setSubject(subject);
            helper.setText(htmlContent, true);      // true = HTML

            mailSender.send(message);
            log.info("📧 邮件发送成功: to={}, subject={}", to, subject);
        } catch (Exception e) {
            log.error("❌ 邮件发送失败: to={}, error={}", to, e.getMessage(), e);
            throw new RuntimeException("邮件发送失败: " + e.getMessage(), e);
        }
    }



}
