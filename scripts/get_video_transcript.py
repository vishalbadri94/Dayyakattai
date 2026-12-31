from youtube_transcript_api import YouTubeTranscriptApi
import sys

video_id = '8fIyyZQSjtI'
print(f'Fetching transcripts for video ID: {video_id}...')
try:
    ytt = YouTubeTranscriptApi()
    transcript_list = ytt.list_transcripts(video_id)
    print('Available transcripts:')
    for t in transcript_list:
        print(f' - {t.language} ({t.language_code}), generated={t.is_generated}')
    
    # Try finding any available transcript
    transcript = None
    try:
        transcript = transcript_list.find_transcript(['ta', 'en', 'hi'])
    except Exception:
        try:
            transcript = transcript_list.find_generated_transcript(['ta', 'en', 'hi'])
        except Exception:
            for t in transcript_list:
                transcript = t
                break
                
    if transcript:
        print(f'Fetching: {transcript.language} ({transcript.language_code})')
        data = transcript.fetch()
        with open('docs/video_8fIyyZQSjtI_transcript.txt', 'w', encoding='utf-8') as f:
            for entry in data:
                start_time = getattr(entry, 'start', 0.0) if hasattr(entry, 'start') else entry.get('start', 0.0)
                text = getattr(entry, 'text', '') if hasattr(entry, 'text') else entry.get('text', '')
                f.write(f'[{start_time:.2f}s] {text}\n')
        print('Saved to docs/video_8fIyyZQSjtI_transcript.txt')
    else:
        print('No transcript found.')
except Exception as e:
    print(f'Error fetching transcript: {e}')
    # Try direct fetch
    try:
        data = YouTubeTranscriptApi().fetch(video_id)
        with open('docs/video_8fIyyZQSjtI_transcript.txt', 'w', encoding='utf-8') as f:
            for entry in data:
                f.write(f'[{entry.start:.2f}s] {entry.text}\n')
        print('Direct fetch saved to docs/video_8fIyyZQSjtI_transcript.txt')
    except Exception as e2:
        print(f'Direct fetch error: {e2}')
