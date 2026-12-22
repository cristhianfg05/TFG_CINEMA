"""Three local Small-Music ending cues, retained as unapproved candidates."""
from pathlib import Path
import subprocess
import sys
import json
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[4]
RAW = ROOT / 'audio_source/raw/music/final_piano'
OUT = Path(__file__).resolve().parent
RAW.mkdir(parents=True, exist_ok=True)
OPTIONS = [
    ('01', 'El recuerdo', 111101, 'A soft intimate solo felt piano instrumental for the quiet ending of a nostalgic abandoned cinema game. Slow unhurried melody, warm rounded piano notes, gentle simple left hand chords, bittersweet family memories gradually turning hopeful, restrained natural dynamics, clear clean recording, delicate sustained final chord, sparse arrangement, about 65 bpm.'),
    ('02', 'Salir al sol', 111102, 'A gentle warm solo piano instrumental, flowing delicate arpeggios and a simple tender melody, bittersweet but peaceful and hopeful, the feeling of leaving an old family cinema and stepping outside into soft sunlight. Light touch, moderate slow tempo about 72 bpm, clean rounded piano tone, restrained emotion, calm resolving ending.'),
    ('03', 'La última luz', 111103, 'Very gentle minimal solo piano instrumental for an intimate farewell in an old cinema. A few clear tender upper piano notes answered by soft low chords, long breathing pauses, reflective and nostalgic but comforting, warm natural room resonance, quiet restrained performance about 58 bpm, simple memorable original melody, peaceful sustained ending.'),
]
NEGATIVE = 'vocals, speech, singing, drums, percussion, harsh treble, distorted piano, static, radio interference, crackle, vinyl noise, hiss, clipping, orchestral climax, dramatic trailer, synthesizer'
records = []
for number, title, seed, prompt in OPTIONS:
    raw = RAW / f'ending_piano_candidate_{number}.wav'
    processed = OUT / f'ending_piano_{number}.wav'
    record = dict(number=number, title=title, seed=seed, prompt=prompt, negative_prompt=NEGATIVE,
                  model='Stable Audio 3 Small-Music / same-s', backend='local TFLite CPU',
                  seconds_requested=40, steps=12, cfg=2.5, status='pending approval',
                  raw=str(raw.relative_to(ROOT)), preview=str(processed.relative_to(ROOT)))
    print(f'GENERATING {number} - {title}', flush=True)
    subprocess.run([sys.executable, str(ROOT/'tools/audio/generate_audio.py'), 'music',
                    '--prompt', prompt, '--negative-prompt', NEGATIVE,
                    '--seconds', '40', '--steps', '12', '--cfg', '2.5', '--seed', str(seed),
                    '--threads', '8', '--output', str(raw)], check=True)
    subprocess.run([sys.executable, str(ROOT/'tools/audio/process_audio.py'), str(raw),
                    str(processed), '--target-lufs', '-20'], check=True)
    subprocess.run([sys.executable, str(ROOT/'tools/audio/validate_audio.py'), str(processed),
                    '--min-seconds', '15', '--max-seconds', '45'], check=True)
    with wave.open(str(processed), 'rb') as w:
        data = np.frombuffer(w.readframes(w.getnframes()), dtype='<i2').astype(np.float32)/32768
        record.update(duration=w.getnframes()/w.getframerate(), sample_rate=w.getframerate(),
                      channels=w.getnchannels(), peak=float(np.max(np.abs(data))),
                      rms=float(np.sqrt(np.mean(data*data))))
    records.append(record)
    (OUT/'candidates.json').write_text(json.dumps(records, ensure_ascii=False, indent=2), encoding='utf8')
    print(f'READY {number}: {processed}', flush=True)
print('ENDING_PIANO_CANDIDATES_READY', flush=True)
