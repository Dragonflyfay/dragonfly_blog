package com.dragonfly.document;

import lombok.Data;
import org.springframework.data.annotation.Id;
import org.springframework.data.elasticsearch.annotations.Document;
import org.springframework.data.elasticsearch.annotations.Field;
import org.springframework.data.elasticsearch.annotations.FieldType;

import java.time.LocalDateTime;

/**
 * 描述：ES文档映射
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/8/27 10:17
 */
@Data
@Document(indexName = "note")
public class NoteDocument {
    @Id private Integer id;
    @Field(type = FieldType.Text, analyzer = "ik_max_word", searchAnalyzer = "ik_smart")
    private String title;
    @Field(type = FieldType.Text, analyzer = "ik_max_word", searchAnalyzer = "ik_smart")
    private String content;
    @Field(type = FieldType.Integer) private Integer topicId;
    @Field(type = FieldType.Integer) private Integer createUser;
    @Field(type = FieldType.Keyword) private String state;

    // ⭐ 补全这些
    @Field(type = FieldType.Keyword) private String coverImg;
    @Field(type = FieldType.Keyword) private String noteCategory;
    @Field(type = FieldType.Integer) private Integer viewsCount;
    @Field(type = FieldType.Integer) private Integer likesCount;
    @Field(type = FieldType.Integer) private Integer commentsCount;
    @Field(type = FieldType.Integer) private Integer favoritesCount;
    @Field(type = FieldType.Keyword) private String createUserName;
    @Field(type = FieldType.Keyword) private String createUserAvatar;
    @Field(type = FieldType.Date) private LocalDateTime createTime;
    @Field(type = FieldType.Date) private LocalDateTime updateTime;
}
