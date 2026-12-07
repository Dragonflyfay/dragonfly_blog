package com.dragonfly.service.impl;

import co.elastic.clients.elasticsearch.ElasticsearchClient;
import co.elastic.clients.elasticsearch._types.ElasticsearchException;
import co.elastic.clients.elasticsearch.core.BulkResponse;
import co.elastic.clients.elasticsearch.core.IndexResponse;
import co.elastic.clients.elasticsearch.core.SearchResponse;
import co.elastic.clients.elasticsearch.core.search.Hit;
import com.dragonfly.document.NoteDocument;
import com.dragonfly.mapper.NoteMapper;
import com.dragonfly.pojo.Note;
import com.dragonfly.service.NoteSearchService;
import com.dragonfly.utils.PageUtils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.BeanUtils;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.elasticsearch.client.erhlc.ElasticsearchRestTemplate;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 描述：
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/8/27 10:19
 */
@Slf4j
@Service
@RequiredArgsConstructor  //自动生成构造器，注入 esTemplate
public class NoteSearchServiceImpl implements NoteSearchService {
    private final ElasticsearchClient esClient;
    private final NoteMapper noteMapper;

    @Override
    public void indexNote(NoteDocument document) {
        try {
            IndexResponse response = esClient.index(i -> i
                    .index("note")
                    .id(document.getId().toString())
                    .document(document)
            );
            log.info("📝 索引笔记: id={}, result={}", document.getId(), response.result());
        } catch (IOException | ElasticsearchException e) {
            log.error("❌ ES 索引失败: id={}, error={}", document.getId(), e.getMessage(), e);
            throw new RuntimeException("ES 索引失败: " + e.getMessage(), e);
        }
    }

    @Override
    public void indexBatch(List<NoteDocument> documents) {
        if (documents == null || documents.isEmpty()) {
            log.warn("⚠️ 批量索引: 文档列表为空");
            return;
        }

        try {
            BulkResponse response = esClient.bulk(b -> {
                b.index("note");
                for (NoteDocument doc : documents) {
                    b.operations(op -> op
                            .index(idx -> idx
                                    .id(doc.getId().toString())
                                    .document(doc)
                            )
                    );
                }
                return b;
            });

            // 检查是否有失败
            if (response.errors()) {
                List<String> failedIds = response.items().stream()
                        .filter(item -> item.error() != null)
                        .map(item -> item.id() + ": " + item.error().reason())
                        .collect(Collectors.toList());
                log.error("❌ 批量索引部分失败: {}", failedIds);
                throw new RuntimeException("批量索引失败: " + failedIds);
            }

            log.info("📦 批量索引完成: {} 条", documents.size());
        } catch (IOException | ElasticsearchException e) {
            log.error("❌ 批量索引失败: {}", e.getMessage(), e);
            throw new RuntimeException("批量索引失败: " + e.getMessage(), e);
        }
    }

    @Override
    public void deleteNote(Integer id) {
        try {
            esClient.delete(d -> d
                    .index("note")
                    .id(id.toString())
            );
            log.info("🗑️ 删除索引: id={}", id);
        } catch (IOException | ElasticsearchException e) {
            log.error("❌ ES 删除失败: id={}, error={}", id, e.getMessage(), e);
            throw new RuntimeException("ES 删除失败: " + e.getMessage(), e);
        }
    }

    @Override
    public void updateNoteFields(Integer noteId, Map<String, Object> fields) {
        if (noteId == null || fields == null || fields.isEmpty()) {
            return;
        }
        try {
            esClient.update(u -> u
                            .index("note")
                            .id(noteId.toString())
                            .doc(fields),
                    Map.class);
            log.debug("🔄 ES 局部更新: id={}, fields={}", noteId, fields);
        } catch (IOException | ElasticsearchException e) {
            // 文档不存在或 ES 异常时不影响主流程
            log.warn("⚠️ ES 局部更新失败: id={}, fields={}, error={}", noteId, fields, e.getMessage());
        }
    }

    @Override
    public void deleteAll() {
        try {
            esClient.deleteByQuery(d -> d
                    .index("note")
                    .query(q -> q.matchAll(m -> m)));
            log.info("🗑️ 已删除索引 note");
        } catch (IOException | ElasticsearchException e) {
            if (e.getMessage() != null && e.getMessage().contains("index_not_found_exception")) {
                log.warn("⚠️ 索引 note 不存在，跳过删除");
                return;
            }
            log.error("❌ 删除索引失败: {}", e.getMessage(), e);
            throw new RuntimeException("删除索引失败: " + e.getMessage(), e);
        }
    }

    @Override
    public List<NoteDocument> search(String keyword) {
        try {
            SearchResponse<NoteDocument> response = esClient.search(s -> s
                            .index("note")
                            .query(q -> q
                                    .multiMatch(m -> m
                                            .query(keyword)
                                            .fields("title^3", "content")
                                    )
                            ),
                    NoteDocument.class
            );

            return response.hits().hits().stream()
                    .map(Hit::source)
                    .collect(Collectors.toList());
        } catch (IOException | ElasticsearchException e) {
            log.error("❌ ES 搜索失败: keyword={}, error={}", keyword, e.getMessage(), e);
            return new ArrayList<>();
        }
    }

    @Override
    public Page<NoteDocument> search(String keyword, Integer topicId, Integer pageNum, Integer pageSize) {
        int safePageNum = PageUtils.pageNum(pageNum);
        int safePageSize = PageUtils.pageSize(pageSize);
        int from = (safePageNum - 1) * safePageSize;

        try {
            // ✅ 使用 Builder 模式构建查询
            var boolQueryBuilder = co.elastic.clients.elasticsearch._types.query_dsl.BoolQuery.of(b -> {
                // 关键词匹配
                if (keyword != null && !keyword.trim().isEmpty()) {
                    b.must(m -> m.multiMatch(mm -> mm
                            .query(keyword)
                            .fields("title^3", "content")
                    ));
                }
                // 话题筛选
                if (topicId != null && topicId > 0) {
                    b.filter(f -> f.term(t -> t
                            .field("topicId")
                            .value(topicId)
                    ));
                }
                // 只搜已发布
                b.filter(f -> f.term(t -> t
                        .field("state")
                        .value("已发布")
                ));
                return b;
            });

            // ✅ 执行搜索
            SearchResponse<NoteDocument> response = esClient.search(s -> s
                            .index("note")
                            .from(from)
                            .size(safePageSize)
                            .query(boolQueryBuilder._toQuery())
                            .sort(so -> so.field(f -> f
                                    .field("createTime")
                                    .order(co.elastic.clients.elasticsearch._types.SortOrder.Desc)
                            )),
                    NoteDocument.class
            );

            List<NoteDocument> items = response.hits().hits().stream()
                    .map(hit -> {
                        NoteDocument doc = hit.source();
                        // 如果有高亮（兼容高亮方法）
                        if (hit.highlight() != null) {
                            if (hit.highlight().containsKey("title")) {
                                doc.setTitle(hit.highlight().get("title").get(0));
                            }
                            if (hit.highlight().containsKey("content")) {
                                doc.setContent(hit.highlight().get("content").get(0));
                            }
                        }
                        return doc;
                    })
                    .collect(Collectors.toList());

            long total = response.hits().total() != null ? response.hits().total().value() : 0;

            return new PageImpl<>(items, PageRequest.of(safePageNum - 1, safePageSize), total);
        } catch (IOException | ElasticsearchException e) {
            log.error("❌ ES 分页搜索失败，回退 MySQL: keyword={}, error={}", keyword, e.getMessage(), e);
            return fallbackSearch(keyword, topicId, safePageNum, safePageSize, from);
        }
    }

    /**
     * ES 不可用时回退 MySQL LIKE 查询，保证搜索页可用。
     */
    private Page<NoteDocument> fallbackSearch(String keyword, Integer topicId,
                                              int pageNum, int pageSize, int from) {
        List<Note> notes = noteMapper.listUserPage(null, topicId, keyword, from, pageSize);
        int total = noteMapper.countUserPage(topicId, keyword, null);
        List<NoteDocument> docs = notes.stream().map(note -> {
            NoteDocument doc = new NoteDocument();
            BeanUtils.copyProperties(note, doc);
            doc.setCreateTime(note.getCreateTime());
            doc.setUpdateTime(note.getUpdateTime());
            return doc;
        }).collect(Collectors.toList());
        return new PageImpl<>(docs, PageRequest.of(pageNum - 1, pageSize), total);
    }

    @Override
    public Page<NoteDocument> searchWithHighlight(String keyword, Integer pageNum, Integer pageSize) {
        int safePageNum = PageUtils.pageNum(pageNum);
        int safePageSize = PageUtils.pageSize(pageSize);
        int from = (safePageNum - 1) * safePageSize;

        try {
            //  先构建查询（复用上面的逻辑）
            var boolQueryBuilder = co.elastic.clients.elasticsearch._types.query_dsl.BoolQuery.of(b -> {
                b.must(m -> m.multiMatch(mm -> mm
                        .query(keyword)
                        .fields("title^3", "content")
                ));
                b.filter(f -> f.term(t -> t
                        .field("state")
                        .value("已发布")
                ));
                return b;
            });

            SearchResponse<NoteDocument> response = esClient.search(s -> s
                            .index("note")
                            .from(from)
                            .size(safePageSize)
                            .query(boolQueryBuilder._toQuery())
                            .highlight(h -> h
                                    .fields("title", f -> f
                                            .preTags("<em class='highlight'>")
                                            .postTags("</em>")
                                            .fragmentSize(100)
                                            .numberOfFragments(1)
                                    )
                                    .fields("content", f -> f
                                            .preTags("<em class='highlight'>")
                                            .postTags("</em>")
                                            .fragmentSize(150)
                                            .numberOfFragments(1)
                                    )
                            )
                            .sort(so -> so.field(f -> f
                                    .field("createTime")
                                    .order(co.elastic.clients.elasticsearch._types.SortOrder.Desc)
                            )),
                    NoteDocument.class
            );

            List<NoteDocument> items = response.hits().hits().stream()
                    .map(hit -> {
                        NoteDocument doc = hit.source();
                        if (hit.highlight() != null) {
                            if (hit.highlight().containsKey("title")) {
                                doc.setTitle(hit.highlight().get("title").get(0));
                            }
                            if (hit.highlight().containsKey("content")) {
                                doc.setContent(hit.highlight().get("content").get(0));
                            }
                        }
                        return doc;
                    })
                    .collect(Collectors.toList());

            long total = response.hits().total() != null ? response.hits().total().value() : 0;

            return new PageImpl<>(items, PageRequest.of(safePageNum - 1, safePageSize), total);
        } catch (IOException | ElasticsearchException e) {
            log.error("❌ ES 高亮搜索失败，回退 MySQL: keyword={}, error={}", keyword, e.getMessage(), e);
            return fallbackSearch(keyword, null, safePageNum, safePageSize, from);
        }
    }
}
