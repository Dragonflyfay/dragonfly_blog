// api/search.js
import request from '@/utils/request.js'

/**
 * ES 搜索（分页）
 */
export const searchNotesService = (params) => {
  return request.get('/search/notes', { params })
}

/**
 * ES 高亮搜索
 */
export const searchNotesWithHighlightService = (params) => {
  return request.get('/search/notes/highlight', { params })
}

/**
 * 重建索引（管理员用）
 */
export const rebuildIndexService = () => {
  return request.post('/search/rebuild')
}
