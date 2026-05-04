# Merge Videos Skill

## English

This package contains a Codex skill named `merge-videos`.

It merges all supported video files in a folder into one output video and asks for one audio choice before merging:

1. Keep audio
2. Remove audio

### What is included

- `skills/merge-videos/SKILL.md`
- `skills/merge-videos/scripts/merge_folder_videos.ps1`
- `skills/merge-videos/agents/openai.yaml`
- `_tools/npm-ffmpeg` bundled FFmpeg and FFprobe
- `Install_MergeVideosSkill.cmd`

### Install

Run:

```cmd
E:\Antigravity\fixVideo\SkillGhepVideo\Install_MergeVideosSkill.cmd
```

The installer copies the skill to:

```text
%USERPROFILE%\.codex\skills\merge-videos
```

It also copies the bundled FFmpeg tools into the installed skill so the workflow does not depend on a global FFmpeg install.

After installation, restart Codex or start a new session so the skill metadata is reloaded.

### Use from Codex

Ask Codex to use `$merge-videos` on a folder of clips. If audio behavior is not already specified, the skill should ask:

```text
Chọn chế độ âm thanh:
1. Giữ âm thanh
2. Xóa âm thanh
```

### Run the script directly

Keep audio:

```powershell
powershell -ExecutionPolicy Bypass -File "E:\Antigravity\fixVideo\SkillGhepVideo\skills\merge-videos\scripts\merge_folder_videos.ps1" -InputDir "D:\videos" -AudioMode Keep
```

Remove audio:

```powershell
powershell -ExecutionPolicy Bypass -File "E:\Antigravity\fixVideo\SkillGhepVideo\skills\merge-videos\scripts\merge_folder_videos.ps1" -InputDir "D:\videos" -AudioMode Remove
```

Prompt for the audio choice:

```powershell
powershell -ExecutionPolicy Bypass -File "E:\Antigravity\fixVideo\SkillGhepVideo\skills\merge-videos\scripts\merge_folder_videos.ps1" -InputDir "D:\videos" -AudioMode Ask
```

### Notes

- Default ordering is by filename.
- Existing merged outputs are excluded by default.
- `Keep` validates video and audio signatures.
- `Remove` validates video signatures and verifies that the output contains no audio stream.
- The merge uses stream copy for speed and to avoid quality loss when the input files match.

## Tiếng Việt

Package này chứa một Codex skill có tên `merge-videos`.

Skill dùng để ghép tất cả video trong một thư mục thành một file đầu ra, và trước khi ghép sẽ đưa ra 2 lựa chọn âm thanh:

1. Giữ âm thanh
2. Xóa âm thanh

### Bên trong package

- `skills/merge-videos/SKILL.md`
- `skills/merge-videos/scripts/merge_folder_videos.ps1`
- `skills/merge-videos/agents/openai.yaml`
- `_tools/npm-ffmpeg` chứa sẵn FFmpeg và FFprobe
- `Install_MergeVideosSkill.cmd`

### Cài đặt

Chạy:

```cmd
E:\Antigravity\fixVideo\SkillGhepVideo\Install_MergeVideosSkill.cmd
```

Script cài đặt sẽ copy skill vào:

```text
%USERPROFILE%\.codex\skills\merge-videos
```

Đồng thời nó cũng copy bộ FFmpeg đi kèm vào skill đã cài, nên workflow không phụ thuộc vào FFmpeg cài toàn máy.

Sau khi cài, hãy khởi động lại Codex hoặc mở session mới để metadata của skill được nạp lại.

### Sử dụng trong Codex

Yêu cầu Codex dùng `$merge-videos` trên thư mục chứa các clip. Nếu bạn chưa nói rõ cách xử lý audio, skill sẽ hỏi:

```text
Chọn chế độ âm thanh:
1. Giữ âm thanh
2. Xóa âm thanh
```

### Chạy script trực tiếp

Giữ âm thanh:

```powershell
powershell -ExecutionPolicy Bypass -File "E:\Antigravity\fixVideo\SkillGhepVideo\skills\merge-videos\scripts\merge_folder_videos.ps1" -InputDir "D:\videos" -AudioMode Keep
```

Xóa âm thanh:

```powershell
powershell -ExecutionPolicy Bypass -File "E:\Antigravity\fixVideo\SkillGhepVideo\skills\merge-videos\scripts\merge_folder_videos.ps1" -InputDir "D:\videos" -AudioMode Remove
```

Để script hỏi lựa chọn:

```powershell
powershell -ExecutionPolicy Bypass -File "E:\Antigravity\fixVideo\SkillGhepVideo\skills\merge-videos\scripts\merge_folder_videos.ps1" -InputDir "D:\videos" -AudioMode Ask
```

### Ghi chú

- Mặc định sắp xếp theo tên file.
- Các file merged cũ sẽ bị bỏ qua theo mặc định.
- `Keep` sẽ kiểm tra chữ ký stream video và audio.
- `Remove` sẽ kiểm tra chữ ký stream video và xác nhận file đầu ra không còn audio stream.
- Workflow dùng stream copy để nhanh và tránh giảm chất lượng khi các file đầu vào tương thích.
