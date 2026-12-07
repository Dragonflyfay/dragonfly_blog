package com.dragonfly.exception;

/**
 * 业务异常：message 可以直接返回给前端。
 */
public class BusinessException extends RuntimeException {

    public BusinessException(String message) {
        super(message);
    }
}
