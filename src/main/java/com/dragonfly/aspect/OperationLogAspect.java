package com.dragonfly.aspect;

import com.dragonfly.anno.LogOperation;
import com.dragonfly.service.OperationLogService;
import com.dragonfly.utils.ThreadLocalUtil;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.annotation.AfterReturning;
import org.aspectj.lang.annotation.Aspect;
import org.springframework.stereotype.Component;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import java.util.Map;

/**
 * 在带 @LogOperation 的方法成功返回后写入操作日志。
 */
@Slf4j
@Aspect
@Component
@RequiredArgsConstructor
public class OperationLogAspect {

    private final OperationLogService operationLogService;

    @AfterReturning(pointcut = "@annotation(logOperation)")
    public void record(JoinPoint joinPoint, LogOperation logOperation) {
        try {
            Map<String, Object> userInfo = ThreadLocalUtil.get();
            String operator = userInfo == null ? "anonymous" : (String) userInfo.get("username");
            String detail = logOperation.detail();
            if (detail == null || detail.isEmpty()) {
                detail = joinPoint.getSignature().getName();
            }
            operationLogService.log(operator, logOperation.module(), logOperation.action(), detail, clientIp());
        } catch (Exception e) {
            // 日志失败不影响主业务
            log.warn("写入操作日志失败: module={}, action={}", logOperation.module(), logOperation.action(), e);
        }
    }

    private String clientIp() {
        ServletRequestAttributes attributes =
                (ServletRequestAttributes) RequestContextHolder.getRequestAttributes();
        if (attributes == null) {
            return "";
        }
        HttpServletRequest request = attributes.getRequest();
        String forwarded = request.getHeader("X-Forwarded-For");
        if (forwarded != null && !forwarded.isEmpty()) {
            return forwarded.split(",")[0].trim();
        }
        String realIp = request.getHeader("X-Real-IP");
        return realIp != null && !realIp.isEmpty() ? realIp : request.getRemoteAddr();
    }
}
