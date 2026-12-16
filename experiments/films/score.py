"""Original stereo underscore, repeated bell motif, train sound and foley."""
import subprocess
import numpy as np


def score(cut, cues, length, rate, fps):
    rng = np.random.default_rng(41)
    bed = np.zeros((length, 2))
    seconds = length / rate
    clock = np.arange(length) / rate

    def add(start, sound, pan=0):
        at = int(start * rate)
        mono = sound[:length-at, None]
        bed[at:at+len(mono)] += mono * np.sqrt([1-pan, 1+pan])

    def bell(start, hz, level, pan=0):
        t = np.arange(rate * 4) / rate
        tone = sum(gain * np.sin(2*np.pi*t*hz*partial) * np.exp(-decay*t)
                   for gain, partial, decay in [(1,1,1.5), (.32,2.004,2.6), (.14,3.02,5)])
        add(start, level*tone*(1-np.exp(-120*t)), pan)

    # A common pedal note, then a change of harmony at the second diary.
    root = 73.416 if cut == "diary" else 65.406
    for i, interval in enumerate([1, 1.5, 2, 3, 4.01]):
        wave = 2*np.pi*clock*root*interval + .36*np.sin(clock*(.58+i*.1))
        add(0, (.016/(1+i*.5)) * np.sin(wave) * (.7+.3*np.sin(clock*1.21+i)), .4*(-1)**i)
    motif = [4, 5.33, 6, 6, 4.75, 3, 4] if cut == "waiter" else [4, 6, 4.75, 3, 6, 5.33]
    for i, cue in enumerate(cues):
        start = cue["start"] / fps
        if i % 2 == 0 or cue["end"]:
            bell(start+.03, root * motif[(i // 2) % len(motif)], .034, .25*(-1)**(i//2))
        if cue["source"] == 6931110:
            # Ceramic clink as the cup touches the saucer.
            bell(start + 1.38, 1208, .022, -.3)
            bell(start + 1.44, 1750, .012, .3)
        if cue["source"] in (28452229, 11384843, 36522768):
            t = np.arange(rate//3) / rate
            noise = np.convolve(rng.normal(size=len(t)), np.ones(12)/12, mode="same")
            add(start+.04, .039*noise*np.sin(3*np.pi*t)**3, -.4)
        if cue["source"] == 5994037:
            for dt in [.05, .21, .32, .51, .82, 1.27, 1.37, 1.55, 1.79, 2.12]:
                t = np.arange(rate//10) / rate
                add(start+dt, (.036*rng.normal(size=len(t))+.04*np.sin(t*2600))*np.exp(-85*t))
        if cue["source"] == 30718610:
            train = subprocess.check_output(["ffmpeg","-v","error","-ss","2","-i",
                "tmp/film/18972213.mp4","-t","3","-ar",str(rate),"-ac","1","-f","f32le","-"])
            x = np.frombuffer(train, dtype="<f4")
            add(start-.42, x*.22*np.sin(np.linspace(0,np.pi,len(x)))**2, .15)
        if cue["source"] == 7594018:
            for dt in [0, .5, 1, 1.5, 2]:
                t = np.arange(rate//12) / rate
                add(start+dt, .068*np.sin(t*8800)*np.exp(-160*t), .3)
    bed *= np.clip(clock/.18, 0, 1)[:, None]
    bed *= np.clip((seconds-clock)/1.7, 0, 1)[:, None]
    return bed
