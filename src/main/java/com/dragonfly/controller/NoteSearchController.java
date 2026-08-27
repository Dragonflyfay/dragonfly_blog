package com.dragonfly.controller;

import com.dragonfly.document.NoteDocument;
import com.dragonfly.mapper.NoteMapper;
import com.dragonfly.pojo.Note;
import com.dragonfly.pojo.Result;
import lombok.RequiredArgsConstructor;
import com.dragonfly.service.NoteSearchService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.BeanUtils;
import org.springframework.data.domain.Page;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 描述：ES搜索控制器
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/8/27 10:20
 */
@Slf4j
@RestController
@RequestMapping("/search")
@RequiredArgsConstructor
public class NoteSearchController {
    private final NoteSearchService noteSearchService;
    private final NoteMapper noteMapper;
    /**
     * 简单搜索（无分页，快速验证用）
     * GET /search/simple?keyword=美食
     */
    @GetMapping("/simple")
    public Result<List<NoteDocument>> simpleSearch(@RequestParam String keyword) {
        List<NoteDocument> results = noteSearchService.search(keyword);
        return Result.success(results);
    }

    /**
     * 分页搜索（前端调用）
     * GET /search/notes?keyword=美食&topicId=1&pageNum=1&pageSize=12
     */
    @GetMapping("/notes")
    public Result<Map<String, Object>> searchNotes(
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Integer topicId,
            @RequestParam(defaultValue = "1") Integer pageNum,
            @RequestParam(defaultValue = "12") Integer pageSize) {

        Page<NoteDocument> page = noteSearchService.search(keyword, topicId, pageNum, pageSize);

        Map<String, Object> result = new HashMap<>();
        result.put("items", page.getContent());
        result.put("total", page.getTotalElements());
        result.put("pageNum", pageNum);
        result.put("pageSize", pageSize);
        result.put("totalPages", page.getTotalPages());

        return Result.success(result);
    }

    /**
     * 高亮搜索（面试展示用）
     * GET /search/notes/highlight?keyword=美食&pageNum=1&pageSize=12
     */
    @GetMapping("/notes/highlight")
    public Result<Map<String, Object>> searchWithHighlight(
            @RequestParam String keyword,
            @RequestParam(defaultValue = "1") Integer pageNum,
            @RequestParam(defaultValue = "12") Integer pageSize) {

        Page<NoteDocument> page = noteSearchService.searchWithHighlight(keyword, pageNum, pageSize);

        Map<String, Object> result = new HashMap<>();
        result.put("items", page.getContent());
        result.put("total", page.getTotalElements());
        result.put("pageNum", pageNum);
        result.put("pageSize", pageSize);
        result.put("totalPages", page.getTotalPages());

        return Result.success(result);
    }

    /**
     * 重建索引（全量同步 MySQL → ES）
     * POST /search/rebuild
     */
    @PostMapping("/rebuild")
    public Result<String> rebuildIndex() {
        try {
            log.info("🔄 开始重建 ES 索引...");

            // 1. 查询所有已发布的笔记
            List<Note> allNotes = noteMapper.listAllPublished();
            if (allNotes.isEmpty()) {
                return Result.success("没有已发布的笔记需要索引");
            }

            log.info("📝 从 MySQL 查询到 {} 条已发布笔记", allNotes.size());

            // 2. 转换为 ES 文档
            List<NoteDocument> documents = allNotes.stream().map(note -> {
                NoteDocument doc = new NoteDocument();
                BeanUtils.copyProperties(note, doc);
                // 手动处理类型转换（BeanUtils 可能处理不好 LocalDateTime）
                doc.setCreateTime(note.getCreateTime());
                doc.setUpdateTime(note.getUpdateTime());
                return doc;
            }).collect(Collectors.toList());

            // 3. 清空旧索引
            noteSearchService.deleteAll();
            log.info("🗑️ 已清空旧索引");

            // 4. 批量索引
            noteSearchService.indexBatch(documents);
            log.info("✅ 索引重建完成，共 {} 条", documents.size());

            return Result.success("索引重建完成，共 " + documents.size() + " 条笔记已同步到 ES");

        } catch (Exception e) {
            log.error("❌ 索引重建失败: {}", e.getMessage(), e);
            return Result.error("索引重建失败: " + e.getMessage());
        }
    }


}
