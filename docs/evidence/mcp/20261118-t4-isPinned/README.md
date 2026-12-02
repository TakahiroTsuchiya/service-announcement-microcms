# microCMS MCP probe — 2026-11-18 11:35 JST, key: t4-isPinned

- endpoint: `https://mcp.microcms.io/mcp/<SERVICE_ID>` (Bearer auth), client: `scripts/mcp-probe.py` (JSON-RPC, read-only)
- server: `{"name": "microcms-mcp-server", "version": "0.0.0"}`, protocolVersion: `2025-06-18`
- tools exposed: 28 (read 11 / write 17)
  - read: microcms_get_api_list, microcms_get_api_info, microcms_get_list_meta, microcms_get_content_meta, microcms_get_media, microcms_get_members, microcms_get_member, microcms_get_roles, microcms_get_role, microcms_get_list, microcms_get_content
  - write: microcms_create_content_published, microcms_create_content_draft, microcms_create_contents_bulk_published, microcms_create_contents_bulk_draft, microcms_update_content, microcms_update_content_draft_only, microcms_delete_content, microcms_patch_content_status, microcms_patch_content_created_by, microcms_update_content_reservation, microcms_delete_media, microcms_upload_media, microcms_create_api, microcms_create_role, microcms_update_role, microcms_delete_role, microcms_update_member_roles (not called)
- microcms_get_api_list: ok; endpoints seen: categories, announcements

| call | HTTP | ms |
|---|---|---|
| initialize  | 200 | 478 |
| notifications/initialized  | 200 | 157 |
| tools/list  | 200 | 1429 |
| tools/call {"name": "microcms_get_api_list", "arguments": {}} | 200 | 1123 |
| tools/call {"name": "microcms_get_api_info", "arguments": {"endpoint": "categories"}} | 200 | 236 |
| tools/call {"name": "microcms_get_list", "arguments": {"endpoint": "categories", "limit": 3}} | 200 | 438 |
| tools/call {"name": "microcms_get_list_meta", "arguments": {"endpoint": "categories", "limit": 3}} | 200 | 235 |
| tools/call {"name": "microcms_get_api_info", "arguments": {"endpoint": "announcements"}} | 200 | 220 |
| tools/call {"name": "microcms_get_list", "arguments": {"endpoint": "announcements", "limit": 3}} | 200 | 302 |
| tools/call {"name": "microcms_get_list_meta", "arguments": {"endpoint": "announcements", "limit": 3}} | 200 | 151 |

Raw responses: `docs/evidence/mcp/20261118-t4-isPinned/` (service ID masked).
