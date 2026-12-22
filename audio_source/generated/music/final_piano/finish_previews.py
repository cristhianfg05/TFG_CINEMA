"""Give the ending previews gentle edges; no loop or production assignment."""
from pathlib import Path
import sys
import subprocess
import json
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[4]
OUT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT/'tools/audio'))
from process_audio import _find_media_tool

records = json.loads((OUT/'candidates.json').read_text(encoding='utf8'))
assert len(records) == 3
for record in records:
    path = ROOT / record['preview']
    if not record.get('preview_fades_applied'):
        with wave.open(str(path), 'rb') as w:
            seconds = w.getnframes()/w.getframerate()
        temp = path.with_name(path.stem+'_faded.wav')
        subprocess.run([_find_media_tool('ffmpeg'), '-y', '-v', 'error', '-i', str(path),
                        '-af', f'afade=t=in:st=0:d=0.15,afade=t=out:st={seconds-1.5:.6f}:d=1.5',
                        '-c:a', 'pcm_s16le', str(temp)], check=True)
        temp.replace(path)
        record['preview_fades_applied'] = True
        record['preview_fades_seconds'] = dict(start=.15, end=1.5)
    subprocess.run([sys.executable,str(ROOT/'tools/audio/validate_audio.py'),str(path),
                    '--min-seconds','15','--max-seconds','45'],check=True)
    with wave.open(str(path), 'rb') as w:
        data=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').astype(np.float32)/32768
        record['peak']=float(np.max(np.abs(data)))
        record['rms']=float(np.sqrt(np.mean(data*data)))
    record['loop_status']='One-shot ending preview; loop editing deferred until selection'
(OUT/'candidates.json').write_text(json.dumps(records,ensure_ascii=False,indent=2),encoding='utf8')
print('ENDING_PIANO_PREVIEWS_VALIDATED')
