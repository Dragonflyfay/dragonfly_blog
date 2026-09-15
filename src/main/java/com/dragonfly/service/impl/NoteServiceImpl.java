package com.dragonfly.service.impl;

import com.dragonfly.document.NoteDocument;
import com.dragonfly.mapper.CommentMapper;
import com.dragonfly.mapper.FavoriteRecordMapper;
import com.dragonfly.mapper.LikeRecordMapper;
import com.dragonfly.mapper.NoteMapper;
import com.dragonfly.mapper.TopicMapper;
import com.dragonfly.pojo.Note;
import com.dragonfly.pojo.PageBean;
import com.dragonfly.service.NoteSearchService;
import com.dragonfly.service.NoteService;
import com.dragonfly.utils.ThreadLocalUtil;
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
 * @param
 * @author 蜻蜓大王
 * @date 2026/5/5 15:25
 */
@Service
public class NoteServiceImpl implements NoteService {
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
//        System.out.println("=== 笔记添加调试信息 ===");
//        System.out.println("标题: " + note.getTitle());
//        System.out.println("状态: " + note.getState());
//        System.out.println("话题ID: " + note.getTopicId());
//        System.out.println("媒体类型: " + note.getNoteCategory());
//        System.out.println("视频URL: " + note.getVideo());
//        System.out.println("封面图: " + note.getCoverImg());

        if ("已发布".equals(note.getState())) {
            note.setPublishTime(LocalDateTime.now());
        }
        syncCoverIntoImages(note);
        initStatisticsFields(note);
        noteMapper.add(note);
        // 如果笔记是已发布状态，增加话题的笔记数量
        if ("已发布".equals(note.getState()) && note.getTopicId() != null) {
            topicMapper.incrementNotesCount(note.getTopicId());
        }
        //同步到ES
        if ("已发布".equals(note.getState())) {
            try {
                NoteDocument doc = new NoteDocument();
                BeanUtils.copyProperties(note, doc);
                noteSearchService.indexNote(doc);
            } catch (Exception e) {
                // ES 同步失败不影响主流程
            }
        }

    }

    private void initStatisticsFields(Note note) {
        if (note.getViewsCount() == null) {
            note.setViewsCount(0);
        }
        if (note.getLikesCount() == null) {
            note.setLikesCount(0);
        }
        if (note.getCommentsCount() == null) {
            note.setCommentsCount(0);
        }
        if (note.getFavoritesCount() == null) {
            note.setFavoritesCount(0);
        }
    }

    /** 封面优先写入图片列表首位 */
    private void syncCoverIntoImages(Note note) {
        if (note.getCoverImg() == null || note.getCoverImg().isEmpty()) {
            return;
        }
        List<String> imgs = note.getImages();
        if (imgs == null) {
            imgs = new ArrayList<>();
        }
        LinkedHashSet<String> ordered = new LinkedHashSet<>();
        ordered.add(note.getCoverImg());
        ordered.addAll(imgs);
        note.setImages(new ArrayList<>(ordered));
    }

    @Override
    public List<Note> list() {
        Map<String, Object> map = ThreadLocalUtil.get();
        Integer userId = (Integer) map.get("id");
        return noteMapper.list(userId);
    }

    @Override
    public Note detail(Integer id) {
        return noteMapper.findById(id);
    }

    @Override
    public void update(Note note) {
        note.setUpdateTime(LocalDateTime.now());

        // 获取更新前的笔记信息，用于判断状态变化
        Note oldNote = noteMapper.findById(note.getId());
        if (oldNote == null) {
            throw new RuntimeException("要更新的笔记不存在");
        }

        String oldState = oldNote.getState();
        String newState = note.getState();
        Integer oldTopicId = oldNote.getTopicId();
        Integer newTopicId = note.getTopicId();

        if ("已发布".equals(newState) && note.getPublishTime() == null) {
            note.setPublishTime(LocalDateTime.now());
        }
        syncCoverIntoImages(note);
        preserveStatistics(oldNote,note);
        noteMapper.update(note);

        // 处理话题笔记数量变化
        // 情况1: 从非发布状态变为发布状态
        if (!"已发布".equals(oldState) && "已发布".equals(newState)) {
            if (newTopicId != null) {
                topicMapper.incrementNotesCount(newTopicId);
            }
        }
        // 情况2: 从发布状态变为非发布状态
        else if ("已发布".equals(oldState) && !"已发布".equals(newState)) {
            if (oldTopicId != null) {
                topicMapper.decrementNotesCount(oldTopicId);
            }
        }
        // 情况3: 话题变更，且都是发布状态
        else if ("已发布".equals(oldState) && "已发布".equals(newState)) {
            if (!oldTopicId.equals(newTopicId)) {
                // 减少旧话题的计数
                if (oldTopicId != null) {
                    topicMapper.decrementNotesCount(oldTopicId);
                }
                // 增加新话题的计数
                if (newTopicId != null) {
                    topicMapper.incrementNotesCount(newTopicId);
                }
            }
        }
    }
    // 保存统计数据
    private void preserveStatistics(Note oldNote, Note newNote) {
        if (newNote.getViewsCount() == null) {
            newNote.setViewsCount(oldNote.getViewsCount());
        }
        if (newNote.getLikesCount() == null) {
            newNote.setLikesCount(oldNote.getLikesCount());
        }
        if (newNote.getCommentsCount() == null) {
            newNote.setCommentsCount(oldNote.getCommentsCount());
        }
        if (newNote.getFavoritesCount() == null) {
            newNote.setFavoritesCount(oldNote.getFavoritesCount());
        }
    }

    @Override
    @Transactional
    public void delete(Integer id) {
        Map<String, Object> map = ThreadLocalUtil.get();
        Integer userId = (Integer) map.get("id");
        String role = (String) map.get("role");

        // 验证笔记是否存在及权限
        // 只有笔记创建者或管理员可以删除
        Note note = noteMapper.findById(id);
        boolean isOwner = note.getCreateUser().equals(userId);

        // 检查是否为管理员或超级管理员（大小写不敏感）
        boolean isAdmin = role != null &&
                (role.toLowerCase().equals("admin") ||
                        role.toLowerCase().equals("super_admin"));

        if (!isOwner && !isAdmin) {
            throw new RuntimeException("没有权限，只能删除自己创建的笔记");
        }


        // 如果删除的是已发布的笔记，减少话题的笔记数量
        if ("已发布".equals(note.getState()) && note.getTopicId() != null) {
            topicMapper.decrementNotesCount(note.getTopicId());
        }

        // 级联清理：删除笔记相关的点赞、收藏、评论记录
        likeRecordMapper.deleteByTarget(1, id);
        favoriteRecordMapper.deleteByTarget(1, id);
        commentMapper.deleteByNoteId(id);

        noteMapper.delete(id);
    }


    @Override
    public PageBean<Note> pageList(Integer pageNum, Integer pageSize, Integer topicId, String state, Integer userId) {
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
        if (ids == null || ids.isEmpty()) {
            return new ArrayList<>();
        }
        return noteMapper.findByIds(ids);
    }

    @Override
    public PageBean<Note> userPageList(Integer pageNum, Integer pageSize, Integer topicId,String keyword, Integer userId) {
        Integer offset = (pageNum - 1) * pageSize;

        List<Note> notes = noteMapper.listUserPage(userId,topicId, keyword, offset, pageSize);

        int total = noteMapper.countUserPage( topicId, keyword,userId);

        PageBean<Note> pageBean = new PageBean<>();
        pageBean.setTotal((long) total);
        pageBean.setItems(notes);

        return pageBean;
    }
}
