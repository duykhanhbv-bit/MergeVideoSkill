---
name: merge-videos
description: "Merge many video clips from a folder into one video with FFmpeg, with a required audio choice: keep original audio or remove audio. Use when the user asks to merge video clips, join MP4/MOV/MKV files, combine recordings, create one output video from a folder, preserve filename order, keep audio, or remove audio."
---

# Merge Videos

Use this skill to merge all video files in a folder into a single output video. Before starting the merge, resolve the audio choice with the user.

## Audio Choice

If the user has not already specified the audio behavior, ask this:

```text
Chon che do am thanh:
1. Giu am thanh
2. Xoa am thanh
```

Map the answer to the script parameter:

- `1`, `Giu am thanh`, or `keep audio` -> `-AudioMode Keep`
- `2`, `Xoa am thanh`, or `remove audio` -> `-AudioMode Remove`

Do not start the merge until the choice is known. If the user already specifies audio behavior, do not ask again.

## Default Workflow

1. Confirm the input folder and list supported video files.
2. Sort inputs by filename by default. For camera files with timestamps in names, filename order usually preserves chronology better than modified time.
3. Exclude prior merged outputs unless the user explicitly asks to include them.
4. Run `scripts/merge_folder_videos.ps1` with `-AudioMode Keep` or `-AudioMode Remove`.
5. Report the output path, input count, order method, audio mode, duration, output size, and verification status.

The script will:

- resolve `ffmpeg` and `ffprobe` from `PATH`, the skill-local `_tools` folder, the packaged `SkillGhepVideo\_tools` folder, or install local npm FFmpeg packages if `npm` is available;
- write a UTF-8 FFmpeg concat list;
- probe stream signatures before merging;
- stop on stream mismatches unless `-AllowMismatch` is explicitly used;
- use stream copy so the merge is fast and avoids quality loss;
- preserve audio with `-AudioMode Keep`;
- remove audio with `-AudioMode Remove` using `-an -c:v copy`;
- verify output duration, stream metadata, and sample frames.

## Run Commands

From the folder that contains the clips:

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.codex\skills\merge-videos\scripts\merge_folder_videos.ps1" -AudioMode Keep
```

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.codex\skills\merge-videos\scripts\merge_folder_videos.ps1" -AudioMode Remove
```

When using the packaged workspace copy before installing the skill:

```powershell
powershell -ExecutionPolicy Bypass -File ".\skills\merge-videos\scripts\merge_folder_videos.ps1" -AudioMode Keep
```

Useful options:

```powershell
# Explicit input/output
powershell -ExecutionPolicy Bypass -File ".\skills\merge-videos\scripts\merge_folder_videos.ps1" -InputDir "D:\videos" -Output "D:\videos\merged.mp4" -AudioMode Remove

# Order by filesystem timestamp instead of filename
powershell -ExecutionPolicy Bypass -File ".\skills\merge-videos\scripts\merge_folder_videos.ps1" -AudioMode Keep -OrderBy LastWriteTime

# Let the script prompt for the two audio choices
powershell -ExecutionPolicy Bypass -File ".\skills\merge-videos\scripts\merge_folder_videos.ps1" -AudioMode Ask

# Skip stream probing when the user explicitly wants a fast attempt
powershell -ExecutionPolicy Bypass -File ".\skills\merge-videos\scripts\merge_folder_videos.ps1" -AudioMode Remove -SkipProbe

# Skip sample-frame verification after output creation
powershell -ExecutionPolicy Bypass -File ".\skills\merge-videos\scripts\merge_folder_videos.ps1" -AudioMode Keep -SkipVerify
```

## Validation Rules

- Prefer stream copy (`-c copy` or `-c:v copy`) when inputs share the same video signature.
- With `-AudioMode Keep`, compare both video and audio signatures and require an audio stream.
- With `-AudioMode Remove`, compare video signatures only and verify the output has no audio streams.
- Check disk space before starting. The output usually needs roughly the same free space as the input total.
- Treat `Unknown: none` metadata streams from camera files as non-fatal because the script maps only video/audio and drops data/subtitle streams.
- Do not run long FFmpeg jobs through a detached background process unless you have verified the child process survives shell teardown.

## Failure Handling

- If `ffmpeg` is not in `PATH`, rely on the bundled `_tools\npm-ffmpeg` copy when available.
- If no bundled FFmpeg exists and `npm` is available, allow the script to install local FFmpeg packages under `_tools\npm-ffmpeg`.
- If neither bundled FFmpeg nor `npm` is available, ask the user to install FFmpeg or provide `-FfmpegPath` and `-FfprobePath`.
- If PowerShell treats native stderr as an error, the script already lowers `$ErrorActionPreference` around native calls.
