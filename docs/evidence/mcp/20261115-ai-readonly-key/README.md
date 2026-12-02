# microCMS MCP probe — 2026-11-15 11:28 JST, key: ai-readonly-key

- endpoint: `https://mcp.microcms.io/mcp/<SERVICE_ID>` (Bearer auth), client: `scripts/mcp-probe.py` (JSON-RPC, read-only)
- server: `{"name": "microcms-mcp-server", "version": "0.0.0"}`, protocolVersion: `2025-06-18`
- tools exposed: 22 (read 9 / write 13)
  - read: microcms_get_api_list, microcms_get_api_info, microcms_get_list_meta, microcms_get_content_meta, microcms_get_media, microcms_get_members, microcms_get_member, microcms_get_list, microcms_get_content
  - write: microcms_create_content_published, microcms_create_content_draft, microcms_create_contents_bulk_published, microcms_create_contents_bulk_draft, microcms_update_content, microcms_update_content_draft_only, microcms_delete_content, microcms_patch_content_status, microcms_patch_content_created_by, microcms_update_content_reservation, microcms_delete_media, microcms_upload_media, microcms_create_api (not called)
- microcms_get_api_list: ok; endpoints seen: categories, announcements

| call | HTTP | ms |
|---|---|---|
| initialize  | 200 | 1327 |
| notifications/initialized  | 200 | 138 |
| tools/list  | 200 | 124 |
| tools/call {"name": "microcms_get_api_list", "arguments": {}} | 200 | 814 |
| tools/call {"name": "microcms_get_api_info", "arguments": {"endpoint": "categories"}} | 200 | 1150 |
| tools/call {"name": "microcms_get_list", "arguments": {"endpoint": "categories", "limit": 3}} | 200 | 394 |
| tools/call {"name": "microcms_get_list_meta", "arguments": {"endpoint": "categories", "limit": 3}} | 200 | 374 |
| tools/call {"name": "microcms_get_api_info", "arguments": {"endpoint": "announcements"}} | 200 | 281 |
| tools/call {"name": "microcms_get_list", "arguments": {"endpoint": "announcements", "limit": 3}} | 200 | 239 |
| tools/call {"name": "microcms_get_list_meta", "arguments": {"endpoint": "announcements", "limit": 3}} | 200 | 181 |

Raw responses: `docs/evidence/mcp/20261115-ai-readonly-key/` (service ID masked).
