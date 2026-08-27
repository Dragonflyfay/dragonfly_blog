package com.dragonfly.service;

import com.dragonfly.document.NoteDocument;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.elasticsearch.client.erhlc.ElasticsearchRestTemplate;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * 描述：
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/8/27 10:19
 */

public interface NoteSearchService {

    /**
     * 单条索引
     */
    void indexNote(NoteDocument document);

    /**
     * 批量索引（全量重建用）
     */
    void indexBatch(List<NoteDocument> documents);

    /**
     * 删除索引
     */
    void deleteNote(Integer id);

    /**
     * 清空所有索引
     */
    void deleteAll();

    /**
     * 关键词搜索（不分页，简单版）
     */
    List<NoteDocument> search(String keyword);

    /**
     * 分页搜索（带话题筛选）
     */
    Page<NoteDocument> search(String keyword, Integer topicId, Integer pageNum, Integer pageSize);

    /**
     * 高亮搜索（返回高亮片段，面试加分项）
     */
    Page<NoteDocument> searchWithHighlight(String keyword, Integer pageNum, Integer pageSize);


}
