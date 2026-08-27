package com.dragonfly.respository;

import com.dragonfly.document.NoteDocument;
import com.dragonfly.pojo.Note;
import org.springframework.data.elasticsearch.repository.ElasticsearchRepository;
import org.springframework.stereotype.Repository;

/**
 * 描述：ES数据访问层
 *
 * @param
 * @author 蜻蜓大王
 * @date 2026/8/27 10:19
 */
@Repository
public interface NoteRepository extends ElasticsearchRepository<NoteDocument, Integer> {
}
