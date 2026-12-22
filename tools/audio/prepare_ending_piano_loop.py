"""Prepare the approved ending piano 02 as a circular cue for ending + credits."""
from pathlib import Path
import sys, subprocess, wave, json
import numpy as np

ROOT=Path(__file__).resolve().parents[2]
source=ROOT/'audio_source/raw/music/final_piano/ending_piano_candidate_02.wav'
processed=ROOT/'audio_source/generated/music/final_piano/ending_piano_02_loop_source.wav'
output=ROOT/'assets/audio/music/ending_piano_02.wav'
subprocess.run([sys.executable,str(ROOT/'tools/audio/process_audio.py'),str(source),str(processed),'--target-lufs','-20'],check=True)
with wave.open(str(processed),'rb') as w:
    rate=w.getframerate();samples=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').reshape(-1,2).astype(np.float64)
n=round(rate*2.0)
fade=np.linspace(0.0,1.0,n)[:,None]
# Start immediately after the source's opening crossfade window; the last
# sample then flows into the first sample at the same source position.
audio=np.concatenate([samples[n:-n],samples[-n:]*(1-fade)+samples[:n]*fade])
audio=np.clip(np.rint(audio),-32767,32767).astype('<i2')
output.parent.mkdir(parents=True,exist_ok=True)
with wave.open(str(output),'wb') as w:
    w.setnchannels(2);w.setsampwidth(2);w.setframerate(rate);w.writeframes(audio.tobytes())
manifest=dict(source=str(source.relative_to(ROOT)),output=str(output.relative_to(ROOT)),
              model='Stable Audio 3 Small-Music / same-s, local TFLite CPU',seed=111102,
              approved='2026-11-11',crossfade_seconds=2.0,duration=len(audio)/rate,
              peak=int(np.max(np.abs(audio.astype(np.int32)))),
              seam_delta=int(np.max(np.abs(audio[0].astype(np.int32)-audio[-1].astype(np.int32)))))
(processed.parent/'ending_piano_02_integration.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf8')
path=processed.parent/'candidates.json'
records=json.loads(path.read_text(encoding='utf8'))
for record in records:
    if record['number']=='02':record['status']='approved for ending and credits'
path.write_text(json.dumps(records,ensure_ascii=False,indent=2),encoding='utf8')
subprocess.run([sys.executable,str(ROOT/'tools/audio/validate_audio.py'),str(output),'--max-seconds','45'],check=True)
print(json.dumps(manifest))
