# After tests/living_tour.tscn -- --film at a fixed 24 fps, from the project root.
$ErrorActionPreference='Stop'
$frames='qa/screenshots/expedition_frames'
$video='builds/Stargate-Galaxie-vivante.mp4'
$ffmpeg='tools/ffmpeg/ffmpeg.exe'
if ((Get-ChildItem -Path $frames -Filter '*.jpg').Count -ne 1344) {throw 'Séquence incomplète'}
$effects=@(
  @('chevron_lock',610,'0.40'),@('kawoosh',1250,'0.46'),
  @('echo_call',7410,'0.58'),@('gate_shift',10410,'0.18'),@('echo_reply',14240,'0.55'),
  @('explosion',26650,'0.42'),@('hyperspace',28100,'0.27'),@('explosion',30030,'0.34'),
  @('gate_shift',31400,'0.23'),@('sgc_return',38490,'0.34'),@('gate_shift',45400,'0.40'),
  @('hyperspace',49020,'0.32'),@('chevron_lock',51280,'0.35'),@('kawoosh',52490,'0.40')
)
$inputs=@('-framerate',24,'-start_number',0,'-i',"$frames/%04d.jpg",'-ss','9','-i','assets/audio/music/chest_of_adventure.mp3')
$graph='[0:v]scale=1600:900:in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,fade=t=in:st=0:d=0.38,fade=t=out:st=55:d=1[v];'
$graph+='[1:a]atrim=duration=56,asetpts=PTS-STARTPTS,aformat=channel_layouts=stereo,volume=0.70,afade=t=in:st=0:d=1,afade=t=out:st=52:d=4[music];'
$tracks='[music]'
$i=2
foreach ($effect in $effects) {
  $inputs+=@('-i',"$frames/$($effect[0]).wav")
  $graph+="[${i}:a]aformat=channel_layouts=stereo,volume=$($effect[2]),adelay=$($effect[1]):all=1[s$i];"
  $tracks+="[s$i]"
  $i++
}
$graph+=$tracks+"amix=inputs=$($i-1):duration=first:normalize=0,alimiter=limit=0.85:level=0[a]"
& $ffmpeg -nostdin -loglevel error -y @inputs -filter_complex $graph -map '[v]' -map '[a]' -t 56 -colorspace bt709 -color_range tv -color_primaries bt709 -color_trc bt709 -c:v libx264 -threads 12 -preset medium -crf 18 -maxrate 12M -bufsize 18M -c:a aac -b:a 192k -ar 48000 -movflags +faststart -metadata 'title=Stargate Expédition — La Galaxie vivante' -metadata 'comment=Images du jeu. Musique « Chest of Adventure » par Eldritch Grim, CC0.' $video
if ($LASTEXITCODE -ne 0) {throw 'Erreur de montage'}
Get-Item -LiteralPath $video | Format-List FullName,Length
