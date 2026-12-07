package com.dragonfly.service.impl;

import com.dragonfly.document.NoteDocument;
import com.dragonfly.exception.BusinessException;
import com.dragonfly.mapper.CommentMapper;
import com.dragonfly.mapper.FavoriteRecordMapper;
import com.dragonfly.mapper.LikeRecordMapper;
import com.dragonfly.mapper.NoteMapper;
import com.dragonfly.mapper.TopicMapper;
import com.dragonfly.pojo.Note;
import com.dragonfly.pojo.PageBean;
import com.dragonfly.service.NoteSearchService;
import com.dragonfly.service.NoteService;
import com.dragonfly.utils.PageUtils;
import com.dragonfly.utils.ThreadLocalUtil;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.BeanUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;

/**
 * 描述：笔记实现类
 *
 * @author 蜻蜓大王
 * @date 2026/5/5 15:25
 */
@Service
public class NoteServiceImpl implements NoteService {

    private static final Logger log = LoggerFactory.getLogger(NoteServiceImpl.class);

    @Autowired
    private NoteMapper noteMapper;
    @Autowired
    private TopicMapper topicMapper;
    @Autowired
    private LikeRecordMapper likeRecordMapper;
    @Autowired
    private FavoriteRecordMapper favoriteRecordMapper;
    @Autowired
    private CommentMapper commentMapper;
    @Autowired
    private NoteSearchService noteSearchService;

    @Transactional
    @Override
    public void add(Note note) {
        note.setCreateTime(LocalDateTime.now());
        note.setUpdateTime(LocalDateTime.now());

        Map<String, Object> map = ThreadLocalUtil.get();
        Integer userId = (Integer) map.get("id");
        note.setCreateUser(userId);

        if ("已发布".equals(note.getState())) {
            note.setPublishTime(LocalDateTime.now());
        }
        syncCoverIntoImages(note);
        initStatisticsFields(note);
        noteMapper.add(note);

        if ("已发布".equals(note.getState()) && note.getTopicId() != null) {
            topicMapper.incrementNotesCount(note.getTopicId());
        }

        // 同步 ES
        if ("已发布".equals(note.getState())) {
            syncToEs(note);
        }
    }

    private void initStatisticsFields(Note note) {
        if (note.getViewsCount() == null) note.setViewsCount(0);
        if (note.getLikesCount() == null) note.setLikesCount(0);
        if (note.getCommentsCount() == null) note.setCommentsCount(0);
        if (note.getFavoritesCount() == null) note.setFavoritesCount(0);
    }

    /** 封面优先写入图片列表首位 */
    private void syncCoverIntoImages(Note note) {
        if (note.getCoverImg() == null || note.getCoverImg().isEmpty()) return;
        List<String> imgs = note.getImages();
        if (imgs == null) imgs = new ArrayList<>();
        LinkedHashSet<String> ordered = new LinkedHashSet<>();
        ordered.add(note.getCoverImg());
        ordered.addAll(imgs);
        note.setImages(new ArrayList<>(ordered));
    }

    /**
     * ⭐ 统一封装 ES 同步（add / update 都用）
     */
    private void syncToEs(Note note) {
        try {
            NoteDocument doc = new NoteDocument();
            BeanUtils.copyProperties(note, doc);
            noteSearchService.indexNote(doc);
            log.info("✅ 笔记同步到 ES: id={}, title={}", note.getId(), note.getTitle());
        } catch (Exception e) {
            log.error("❌ 笔记同步 ES 失败: id={}", note.getId(), e);
            // 不影响主流程
        }
    }

    @Override
    public List<Note> list() {
        Map<String, Object> map = ThreadLocalUtil.get();
        Integer userId = (Integer) map.get("id");
        return noteMapper.list(userId);
    }

    @Override
    public Note detail(Integer id) {
        Note note = noteMapper.findById(id);
        if (note == null) {
            return null;
        }
        // 非已发布笔记只允许作者或管理员查看
        if (!"已发布".equals(note.getState())) {
            Map<String, Object> map = ThreadLocalUtil.get();
            Integer userId = map == null ? null : (Integer) map.get("id");
            String role = map == null ? null : (String) map.get("role");
            boolean owner = userId != null && userId.equals(note.getCreateUser());
            if (!owner && !isAdmin(role)) {
                throw new BusinessException("没有权限查看该笔记");
            }
        }
        return note;
    }

    private boolean isAdmin(String role) {
        return role != null
                && (role.equalsIgnoreCase("admin") || role.equalsIgnoreCase("super_admin"));
    }

    @Override
    public void update(Note note) {
        note.setUpdateTime(LocalDateTime.now());

        Note oldNote = noteMapper.findById(note.getId());
        if (oldNote == null) {
            throw new BusinessException("要更新的笔记不存在");
        }

        // 只有作者或管理员可以更新笔记
        Map<String, Object> map = ThreadLocalUtil.get();
        Integer currentUserId = map == null ? null : (Integer) map.get("id");
        String role = map == null ? null : (String) map.get("role");
        if (currentUserId == null
                || (!currentUserId.equals(oldNote.getCreateUser()) && !isAdmin(role))) {
            throw new BusinessException("没有权限，只能修改自己创建的笔记");
        }

        String oldState = oldNote.getState();
        String newState = note.getState();
        Integer oldTopicId = oldNote.getTopicId();
        Integer newTopicId = note.getTopicId();

        if ("已发布".equals(newState) && note.getPublishTime() == null) {
            note.setPublishTime(LocalDateTime.now());
        }
        syncCoverIntoImages(note);
        preserveStatistics(oldNote, note);
        noteMapper.update(note);

        // ============ 话题笔记数量联动 ============
        if (!"已发布".equals(oldState) && "已发布".equals(newState)) {
            if (newTopicId != null) topicMapper.incrementNotesCount(newTopicId);
        } else if ("已发布".equals(oldState) && !"已发布".equals(newState)) {
            if (oldTopicId != null) topicMapper.decrementNotesCount(oldTopicId);
        } else if ("已发布".equals(oldState) && "已发布".equals(newState)) {
            if (oldTopicId != null && !oldTopicId.equals(newTopicId)) {
                topicMapper.decrementNotesCount(oldTopicId);
                if (newTopicId != null) topicMapper.incrementNotesCount(newTopicId);
            }
        }

        // ============ ⭐ ES 同步 ============
        // 已发布 → 写入/更新索引
        // 非发布（草稿/下架）→ 从索引中删除
        try {
            if ("已发布".equals(newState)) {
                syncToEs(note);
            } else {
                noteSearchService.deleteNote(note.getId());
                log.info("🗑️ 笔记从 ES 移除: id={}, state={}", note.getId(), newState);
            }
        } catch (Exception e) {
            log.error("❌ 笔记 {} 同步 ES 失败", note.getId(), e);
        }
    }

    private void preserveStatistics(Note oldNote, Note newNote) {
        if (newNote.getViewsCount() == null) newNote.setViewsCount(oldNote.getViewsCount());
        if (newNote.getLikesCount() == null) newNote.setLikesCount(oldNote.getLikesCount());
        if (newNote.getCommentsCount() == null) newNote.setCommentsCount(oldNote.getCommentsCount());
        if (newNote.getFavoritesCount() == null) newNote.setFavoritesCount(oldNote.getFavoritesCount());
    }

    @Override
    @Transactional
    public void delete(Integer id) {
        Map<String, Object> map = ThreadLocalUtil.get();
        Integer userId = (Integer) map.get("id");
        String role = (String) map.get("role");

        Note note = noteMapper.findById(id);
        if (note == null) {
            throw new BusinessException("笔记不存在");
        }
        boolean isOwner = note.getCreateUser().equals(userId);

        if (!isOwner && !isAdmin(role)) {
            throw new BusinessException("没有权限，只能删除自己创建的笔记");
        }

        if ("已发布".equals(note.getState()) && note.getTopicId() != null) {
            topicMapper.decrementNotesCount(note.getTopicId());
        }

        // 级联清理
        likeRecordMapper.deleteByTarget(1, id);
        favoriteRecordMapper.deleteByTarget(1, id);
        commentMapper.deleteByNoteId(id);

        noteMapper.delete(id);

        // ⭐ 同步删除 ES
        try {
            noteSearchService.deleteNote(id);
            log.info("🗑️ 笔记从 ES 移除: id={}", id);
        } catch (Exception e) {
            log.error("❌ 删除 ES 索引失败: id={}", id, e);
        }
    }

    @Override
    public PageBean<Note> pageList(Integer pageNum, Integer pageSize, Integer topicId, String state, Integer userId) {
        pageNum = PageUtils.pageNum(pageNum);
        pageSize = PageUtils.pageSize(pageSize);
        Integer offset = (pageNum - 1) * pageSize;
        List<Note> notes = noteMapper.listByPage(userId, topicId, state, offset, pageSize);
        int total = noteMapper.countByFilters(userId, topicId, state);
        PageBean<Note> pageBean = new PageBean<>();
        pageBean.setTotal((long) total);
        pageBean.setItems(notes);
        return pageBean;
    }

    @Override
    public List<Note> getByIds(List<Integer> ids) {
        if (ids == null || ids.isEmpty()) return new ArrayList<>();
        return noteMapper.findByIds(ids);
    }

    @Override
    public PageBean<Note> userPageList(Integer pageNum, Integer pageSize, Integer topicId, String keyword, Integer userId) {
        pageNum = PageUtils.pageNum(pageNum);
        pageSize = PageUtils.pageSize(pageSize);
        Integer offset = (pageNum - 1) * pageSize;
        List<Note> notes = noteMapper.listUserPage(userId, topicId, keyword, offset, pageSize);
        int total = noteMapper.countUserPage(topicId, keyword, userId);
        PageBean<Note> pageBean = new PageBean<>();
        pageBean.setTotal((long) total);
        pageBean.setItems(notes);
        return pageBean;
    }
}