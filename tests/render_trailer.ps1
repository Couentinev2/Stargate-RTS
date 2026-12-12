# Run from the repository root after tests/expedition_trailer.tscn -- --film at 24 fps.
$ErrorActionPreference = 'Stop'
$frames = 'qa/screenshots/trailer'
$video = 'builds/Stargate-Expedition-Trailer.mp4'
$ffmpeg = 'tools/ffmpeg/ffmpeg.exe'
if (!(Test-Path -LiteralPath $ffmpeg)) { $ffmpeg = (Get-Command ffmpeg -ErrorAction Stop).Source }
for ($i=0; $i -lt 1440; $i++) {
    if (!(Test-Path -LiteralPath ("$frames/{0:D4}.jpg" -f $i))) { throw "Image manquante $i" }
}
$effects = @(
    @('qa/screenshots/trailer/chevron.wav', 580, '0.35'),
    @('qa/screenshots/trailer/chevron.wav', 1300, '0.37'),
    @('qa/screenshots/trailer/chevron.wav', 2020, '0.41'),
    @('qa/screenshots/trailer/chevron_lock.wav', 2740, '0.46'),
    @('qa/screenshots/trailer/kawoosh.wav', 3200, '0.79'),
    @('qa/screenshots/trailer/sgc_return.wav', 5420, '0.125'),
    @('assets/audio/place.ogg', 9700, '0.31'),
    @('assets/audio/build.ogg', 10600, '0.23'),
    @('assets/audio/thud.ogg', 12150, '0.35'),
    @('qa/screenshots/trailer/gate_shift.wav', 13480, '0.3'),
    @('qa/screenshots/trailer/splash.wav', 15875, '0.38'),
    @('qa/screenshots/trailer/echo_reply.wav', 21960, '0.26'),
    @('qa/screenshots/trailer/echo_call.wav', 26030, '0.41'),
    @('qa/screenshots/trailer/gate_shift.wav', 31000, '0.23'),
    @('assets/audio/thud.ogg', 32600, '0.31'),
    @('qa/screenshots/trailer/sgc_return.wav', 35050, '0.16'),
    @('assets/audio/place.ogg', 36840, '0.32'),
    @('assets/audio/hit.ogg', 41655, '0.24'),
    @('assets/audio/hit_2.ogg', 42120, '0.25'),
    @('qa/screenshots/trailer/explosion.wav', 42480, '0.25'),
    @('assets/audio/hit.ogg', 43480, '0.23'),
    @('assets/audio/hit_2.ogg', 44100, '0.29'),
    @('qa/screenshots/trailer/explosion.wav', 44710, '0.24'),
    @('qa/screenshots/trailer/hyperspace.wav', 45500, '0.32'),
    @('qa/screenshots/trailer/explosion.wav', 47200, '0.55'),
    @('qa/screenshots/trailer/echo_call.wav', 48500, '0.17'),
    @('qa/screenshots/trailer/hyperspace.wav', 50980, '0.35'),
    @('qa/screenshots/trailer/chevron_lock.wav', 53650, '0.41'),
    @('qa/screenshots/trailer/kawoosh.wav', 54130, '0.67'),
    @('assets/audio/thud.ogg', 55600, '0.39')
)
$inputs = @('-framerate',24,'-start_number',0,'-i',"$frames/%04d.jpg",'-ss','45','-i','assets/audio/music/chest_of_adventure.mp3')
$graph = '[1:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,volume=.54,afade=t=in:st=0:d=2.4[score];'
$tracks = '[score]'
$i = 2
foreach ($cue in $effects) {
    $inputs += @('-i', $cue[0])
    $graph += "[${i}:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,adelay=$($cue[1]):all=1,volume=$($cue[2])[s$i];"
    $tracks += "[s$i]"
    $i++
}
$graph += $tracks+"amix=inputs=$($i-1):duration=first:normalize=0,alimiter=limit=.87:level=false,afade=t=out:st=57.65:d=2.3[mix]"
New-Item -ItemType Directory -Path 'builds' -Force | Out-Null
& $ffmpeg -nostdin -y -hide_banner -loglevel error @inputs -t 60 -filter_complex $graph -map '0:v' -map '[mix]' `
    -vf 'scale=1600:900:in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p' `
    -colorspace bt709 -color_range tv -color_primaries bt709 -color_trc bt709 `
    -c:v libx264 -threads 10 -preset medium -crf 17 -maxrate 15M -bufsize 26M -c:a aac -ar 48000 -ac 2 -b:a 192k -movflags +faststart `
    -metadata 'title=Stargate Expédition – Bande-annonce' -metadata 'comment=Captures de jeu et scènes mises en place dans Godot. Chest of Adventure – Eldritch Grim (CC0).' $video
if ($LASTEXITCODE -ne 0) { throw 'Échec du montage' }
Get-Item -LiteralPath $video | Format-List FullName,Length
