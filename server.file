import os, shutil, subprocess, uuid
from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.responses import FileResponse

app = FastAPI(title="SA Media Audio Separator")
WORK = "jobs"
os.makedirs(WORK, exist_ok=True)
STEMS = ["vocals", "drums", "bass", "other"]

@app.post("/separate")
async def separate(file: UploadFile = File(...)):
    job = uuid.uuid4().hex
    folder = os.path.join(WORK, job)
    os.makedirs(folder)
    ext = os.path.splitext(file.filename or "audio.mp3")[1] or ".mp3"
    src = os.path.join(folder, "input" + ext)
    with open(src, "wb") as f:
        shutil.copyfileobj(file.file, f)
    out = os.path.join(folder, "out")
    cmd = ["python", "-m", "demucs", "-n", "htdemucs", "--mp3", "-o", out, src]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        raise HTTPException(500, "Separation failed")
    return {"job": job, "stems": STEMS}

@app.get("/stem/{job}/{name}")
async def stem(job: str, name: str):
    if name not in STEMS or not job.isalnum():
        raise HTTPException(404)
    path = os.path.join(WORK, job, "out", "htdemucs", "input", name + ".mp3")
    if not os.path.exists(path):
        raise HTTPException(404)
    return FileResponse(path, media_type="audio/mpeg", filename=name + ".mp3")
