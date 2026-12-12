# Rebuild both trailers including footage with ./tests/rts_trailer.ps1 -Capture
# Without -Capture, reuses both sequences from tests/rts_trailer.tscn.
# Run from project root, with PowerShell 7. No downloads or resources from the TV show.
param(
    [ValidateSet('FR','EN','both')][string]$Edition='both',
    [switch]$AudioOnly, [switch]$ReuseScore, [switch]$Preview, [switch]$Capture
)
$ErrorActionPreference='Stop'
$ff='tools/ffmpeg/ffmpeg.exe'
$dir='qa/screenshots/rts_film'
$rate=24
$seconds=60
$score="$dir/score.wav"
$music='assets/audio/music/chest_of_adventure.mp3'
$culture=[Globalization.CultureInfo]::InvariantCulture
function DecimalString([double]$n) { $n.ToString('0.###',$culture) }

if (!$AudioOnly -and !$Capture -and !(Test-Path -LiteralPath "$dir/fr/0000.jpg")) {
    throw 'No captured frames. Run ./tests/rts_trailer.ps1 -Capture to record and encode both editions.'
}
if ($Capture) {
    $godot=(Resolve-Path -LiteralPath 'tools/godot/Godot_v4.8-stable_win64_console.exe').Path
    New-Item -ItemType Directory -Path 'qa/logs' -Force | Out-Null
    foreach ($code in @('fr','en')) {
        $log="qa/logs/rts-trailer-$code.log"
        $options="--path . --log-file $log --windowed --resolution 1920x1080 --fixed-fps 24 --audio-driver Dummy --quit-after 2200 res://tests/rts_trailer.tscn -- --film --lang=$code"
        if ($code -eq 'en') { $options+=' --hud-only' }
        $proc=Start-Process -WindowStyle Hidden -FilePath $godot -ArgumentList $options -Wait -PassThru
        if ($proc.ExitCode -or !(Select-String -LiteralPath $log -Quiet -Pattern 'Rushes [0-9]+ checks, 0 errors')) {
            throw "Godot capture failed. See $log"
        }
    }
}

function Write-Score {
    # One source per sample, with a tap for every hit. Times in milliseconds.
    # Each cue contains sample, time, gain and optional stereo pan or pitch.
    $cues=@(
        @('thunder',0,.44), @('chevron',60,.22,-.3), @('klaxon',300,.084,.23),
        @('chevron_lock',790,.35), @('kawoosh',1170,.90), @('explosion',1330,.22,0,.68),
        @('thud.ogg',2460,.60), @('thunder',2470,.40,0,.79), @('alert',2750,.49),
        @('blast_door.ogg',3290,.34,.30,.85), @('staff.mp3',4400,1.8,-.16),
        @('mg',5030,.21,-.43), @('smg',5170,.22,-.43), @('smg',5290,.25,-.36),
        @('staff',5480,.22,.3), @('boom_small',5750,.28,.29),
        @('mg',5950,.25,-.50), @('mg',6110,.25,-.43), @('staff',6260,.19,.34),
        @('explosion',6450,.33,.14), @('order',7050,.72), @('echo_call',7120,.31),
        @('iris.ogg',8190,.44,.12), @('shutdown',8550,.28),
        @('place.ogg',9010,1.20,-.35), @('thud.ogg',9440,.61,.12),
        @('place.ogg',9750,1.35,.4), @('build.ogg',10020,.8,.3),
        @('blast_door.ogg',10960,.80,-.20), @('build.ogg',11390,.65,.24),
        @('build.ogg',11730,.68,.32), @('thud.ogg',12180,.48,-.2),
        @('rings',12560,.24), @('order',12990,.64), @('splash',13970,1.05,.20),
        @('splash',14400,.70,-.1), @('gate_shift',14950,1.35),
        @('order',15100,.45), @('hyperspace_rec.mp3',16590,2.50),
        @('hyperspace',16740,.32,0,.85), @('kawoosh',17000,.39,0,1.35),
        @('splash',17850,.8), @('splash',18490,.47,-.22),
        @('promote.mp3',19630,1.5), @('echo_reply',19900,.32),
        @('place.ogg',22450,.75), @('order',23130,.83), @('sgc_return',23240,.25),
        @('thud.ogg',24200,.35,.22), @('thud.ogg',24550,.34,.25,.85),
        @('glider.mp3',25220,2.1,.23), @('thunder',25840,.36,0,1.26),
        @('rings',25980,.22,0,.67), @('chevron',27410,.19,.22),
        @('staff.mp3',27890,2.05,.25), @('staff',28250,.29,.24),
        @('smg',28590,.22,-.52), @('mg',28700,.22,-.47), @('boom_small',28850,.25,.37),
        @('staff',29030,.25,.36), @('smg',29490,.24,-.43), @('mg',29690,.21,-.43),
        @('explosion',30000,.26,.13,.94), @('order',30940,.59),
        @('mg',31240,.24,-.4), @('mg',31480,.25,-.38), @('missile',31800,.70,-.14),
        @('boom_small',32260,.31,.29), @('smg',32600,.23,-.4), @('mg',32750,.25,-.37),
        @('missile',33050,.58,-.24), @('explosion',33690,.67),
        @('thunder',33780,.24,0,.90), @('boom_small',34140,.25,.21),
        @('echo_call',35000,.69), @('alert',35060,.34), @('alert',35500,.30),
        @('glider.mp3',36320,2.7,-.25), @('hyperspace',36950,.45,.17,.68),
        @('thunder',37020,.59), @('capital_beam.mp3',37810,2.60,.35),
        @('staff',38860,.31,.33), @('mg',39020,.26,-.3), @('mg',39220,.25,-.26),
        @('staff.mp3',39330,1.60,.34), @('boom_small',39600,.25,-.11),
        @('mg',40100,.24,-.37), @('smg',40270,.27,-.26), @('explosion',40460,.42,.24),
        @('order',41260,.70), @('thud.ogg',41390,.44,-.2), @('thud.ogg',41700,.43,.23,.79),
        @('thud.ogg',42010,.49,-.13), @('thud.ogg',42350,.47,.13,.87),
        @('x302.mp3',42600,2.45,.26), @('thunder',43530,.37),
        @('missile',43820,.58), @('staff',44160,.25,-.34), @('mg',44320,.27,.4),
        @('mg',44480,.22,.40), @('boom_small',44600,.25,-.22), @('staff.mp3',44810,1.92,-.16),
        @('smg',45000,.29,.35), @('mg',45140,.30,.21), @('missile',45400,.5,.21),
        @('explosion',45710,.37), @('staff',46070,.23,-.35), @('mg',46230,.28,.30),
        @('explosion',46630,.34,.27,.74), @('mg',47030,.25,.36), @('mg',47200,.23,.32),
        @('boom_small',47370,.29,-.38), @('staff',47610,.31,-.35),
        @('mg',47970,.27,.23), @('smg',48110,.25,.27), @('explosion',48260,.44,-.2),
        @('staff',48580,.23,-.3), @('mg',48810,.21,.3), @('x302.mp3',48930,2.25,.28),
        @('capital_beam.mp3',49650,3.19,-.3), @('capital_beam.mp3',50010,2.7,.43,.80),
        @('missile',50460,.6,-.30), @('thunder',51090,.48), @('explosion',51170,.71,.32,.82),
        @('boom_small',51640,.36,.28), @('chevron_lock',52530,.35),
        @('gate_shift',52980,1.13), @('kawoosh',53640,1.04), @('explosion',53800,.21,0,.78),
        @('hyperspace_rec.mp3',55150,2.18), @('chevron_lock',55480,.37,0,.68),
        @('thunder',55510,.66,0,.86), @('echo_reply',55850,.44), @('shutdown',58600,.28)
    )
    $tracks=@(
        '[0:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,asplit=3[t1][t2][t3]',
        '[t1]atrim=start=0:end=7.5,asetpts=PTS-STARTPTS,volume=0.72,afade=t=in:st=0:d=0.3,afade=t=out:st=6.7:d=0.8[intro]',
        '[t2]atrim=start=34.93:end=62.93,asetpts=PTS-STARTPTS,volume=0.60,afade=t=in:st=0:d=0.05,afade=t=out:st=27.4:d=0.6,adelay=6930:all=1[build]',
        '[t3]atrim=start=80.95:end=105,asetpts=PTS-STARTPTS,volume=0.69,afade=t=in:st=0:d=0.05,adelay=37450:all=1[finale]'
    )
    $mix='[intro][build][finale]'
    $inputs=@('-i',$music)
    $hit=0
    $stem=0
    foreach ($src in ($cues | Group-Object -Property {$_[0]})) {
        $stem++
        $path=if ($src.Name.Contains('.')) { 'assets/audio/'+$src.Name } else { "$dir/sfx/"+$src.Name+'.wav' }
        $inputs+=@('-i',$path)
        $tapList=1..$src.Count | ForEach-Object { '[tap'+($hit+$_)+']' }
        $tracks+='['+$stem+':a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,asplit='+$src.Count+($tapList -join '')
        foreach ($cue in $src.Group) {
            $hit++
            $l=DecimalString ($cue[2]*(1-[Math]::Max(0.,[double]$cue[3])))
            $r=DecimalString ($cue[2]*(1+[Math]::Min(0.,[double]$cue[3])))
            $pitch=if ($cue[4]) { 'asetrate='+[int](48000*$cue[4])+',aresample=48000,' } else { '' }
            $tracks+="[tap$hit]"+$pitch+"pan=stereo|c0=$l*c0|c1=$r*c1,adelay="+$cue[1]+":all=1[s$hit]"
            $mix+="[s$hit]"
        }
    }
    $tracks+=$mix+'amix=inputs='+($hit+3)+':normalize=0,alimiter=limit=0.89:level=false:latency=true,afade=t=out:st=58.5:d=1.45,atrim=duration=60[out]'
    ($tracks -join ";`n") | Set-Content -Encoding ascii -LiteralPath "$dir/mix.txt"
    & $ff -y -v error @inputs -/filter_complex "$dir/mix.txt" -map '[out]' -ar 48000 -ac 2 -c:a pcm_s24le $score
    if ($LASTEXITCODE) { throw "Audio render failed" }
    Write-Output "Score rendered with $hit cues across $stem sources"
}
if (!$ReuseScore) { Write-Score }
if ($AudioOnly) { return }

function Stamp([double]$time) { [TimeSpan]::FromSeconds($time).ToString('h\:mm\:ss\.ff') }
function Caption([double]$from,[double]$until,[int]$layer,[string]$copy) {
    $lines.Add("Dialogue: $layer,$(Stamp $from),$(Stamp $until),Base,,0,0,0,,$copy")
}
function Label([string]$fr,[string]$en) { if ($isEn) { $en } else { $fr } }
function LowerThird([double]$from,[double]$until,[string]$callsign,[string]$message,[string]$tone='radio',[int]$y=830) {
    $color=switch ($tone) {
        'order' { '92D5FF' }
        'warning' { '7A9AFF' }
        default { 'FFEB81' }
    }
    $h=if($tone -eq 'order'){ 110 } else { 94 }
    $pitch=if($tone -eq 'order'){ 3 } else { 1 }
    # A diffuse navy wash behind the text, a segmented beacon and two lines.
    $shade=$y-36
    $base=$y+43
    $tag=$y-7
    $width=[int][math]::Min(1700,530+30*$message.Length)
    Caption $from $until 1 ('{\an7\pos(-180,'+$shade+')\1c&H120803&\1a&H36&\fad(130,180)\blur85\p1}m 0 0 l '+$width+' 0 '+$width+' 258 0 258')
    Caption $from $until 2 ('{\an7\pos(107,'+($y+8)+')\1c&H'+$color+'&\fad(45,160)\fscy12\t(0,220,\fscy100)\p1}m 0 0 l 8 0 8 14 0 14 m 0 24 l 8 24 8 131 0 131')
    Caption $from $until 3 ('{\an7\move(151,'+$tag+',143,'+$tag+',0,425)\fs50\b700\fsp5\c&H'+$color+'&\fad(80,155)\bord0.8\3c&H160C04&\3a&H79&\blur1}'+$callsign)
    Caption ($from+.075) $until 4 ('{\an7\move(164,'+$base+',140,'+$base+',0,340)\fs'+$h+'\b700\fsp'+$pitch+'\fad(150,140)\bord1.6\blur1.2\3c&H140A04&\3a&H68&\shad2.5\4a&H50&}'+$message)
}
function Write-Titles([string]$edition) {
    $isEn=$edition -eq 'EN'
    $lines=[System.Collections.Generic.List[string]]::new()
    $lines.Add(@"
[Script Info]
Title: Stargate Expedition
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080
ScaledBorderAndShadow: yes
YCbCr Matrix: TV.709
WrapStyle: 2

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Base,Saira Condensed,75,&H00FAF8F2,&H0000FFFF,&H00100803,&H00080202,0,0,0,0,100,100,0,0,1,0,0,5,0,0,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"@)
    LowerThird .15 2.47 (Label 'SGC   /   NIVEAU 28' 'SGC   /   LEVEL 28') (Label 'Activation extérieure !' 'Incoming wormhole!') 'warning'
    LowerThird 2.72 5.47 (Label "SÉKHEM   /   GRAND MAÎTRE GOA’ULD" "SÉKHEM   /   GOA’ULD SYSTEM LORD") (Label 'Votre monde est à moi.' 'Your world is mine.') 'warning'
    LowerThird 7.02 9.50 (Label 'GÉNÉRALE VALMONT' 'GENERAL VALMONT') (Label 'Relancez le programme.' 'Reactivate the program.')
    LowerThird 9.93 12.69 (Label 'TERRE   /   AILE NORD' 'EARTH   /   NORTH WING') (Label 'BÂTISSEZ VOTRE BASE' 'BUILD YOUR BASE') 'order' 92
    LowerThird 12.89 14.98 (Label 'SG-1   /   DÉPART' 'SG-1   /   DEPARTURE') (Label 'En route pour Abydos.' 'Heading to Abydos.')
    LowerThird 19.76 22.49 (Label 'CIMMÉRIA   /   PREMIER CONTACT' 'CIMMERIA   /   FIRST CONTACT') (Label "Vous aussi, vous combattez les Goa’uld ?" "You fight the Goa’uld too?") 'radio' 95
    LowerThird 26.05 29.08 (Label 'CHULAK   /   LA ROUTE DU NAQUADAH' 'CHULAK   /   THE NAQUADAH ROUTE') (Label 'INTERCEPTEZ LE CONVOI' 'INTERCEPT THE CONVOY') 'order' 95
    LowerThird 31.03 33.52 (Label 'CHULAK   /   VEINE NOIRE' 'CHULAK   /   BLACK VEIN') (Label 'SABOTEZ LA MINE' 'SABOTAGE THE MINE') 'order' 95
    $sos=Label 'CIMMÉRIA   /   APPEL DE DÉTRESSE' 'CIMMERIA   /   DISTRESS CALL'
    LowerThird 35.00 37.00 $sos (Label 'SG-1, vous nous recevez ?' 'SG-1, do you copy?') 'warning'
    LowerThird 37.00 38.75 $sos (Label 'Ils sont déjà là !' "They’re already here!") 'warning'
    LowerThird 41.32 43.99 (Label 'ABYDOS   /   CONTRE-OFFENSIVE' 'ABYDOS   /   COUNTERATTACK') (Label 'PRENEZ LE COMMANDEMENT' 'TAKE COMMAND') 'order' 95
    # The gate keeps moving right through the closing title.
    Caption 55.08 60 1 '{\an7\pos(-2,-2)\1c&H201004&\1a&H35&\fad(490,0)\p1}m 0 0 l 1924 0 1924 1084 0 1084'
    Caption 55.52 60 2 '{\an5\pos(960,454)\fnCinzel\fs255\fsp21\c&HFFF9EB&\bord8\3c&HFFB05B&\3a&H7A&\blur23\fscx95\fscy95\t(0,4200,\fscx102\fscy102)\fad(210,450)}STARGATE'
    Caption 55.52 60 3 '{\an5\pos(960,454)\fnCinzel\fs255\fsp21\c&HFFF9EB&\bord1.6\3c&HFFF8EC&\blur0.5\fscx95\fscy95\t(0,4200,\fscx102\fscy102)\fad(210,450)}STARGATE'
    Caption 55.82 60 4 ('{\an5\pos(960,623)\fs109\b700\fsp21\t(0,3800,\fsp27)\c&H9FD8FF&\fad(330,450)}'+(Label 'EXPÉDITION' 'EXPEDITION'))
    foreach ($pt in @(460,1460)) {
        Caption 55.88 60 4 ('{\an5\pos('+$pt+',623)\p1\1c&H9FD8FF&\fad(410,450)\fscx5\t(0,690,\fscx100)}m 0 0 l 242 0 242 3 0 3')
    }
    Caption 56.48 60 4 ('{\an5\pos(960,787)\fs57\b700\fsp5\c&HFFF7DA&\fad(510,430)}'+(Label 'STRATÉGIE EN TEMPS RÉEL     •     12 MONDES     •     UNE GALAXIE' 'REAL-TIME STRATEGY     •     12 WORLDS     •     ONE GALAXY'))
    $lines | Set-Content -Encoding utf8 -LiteralPath "$dir/titles-$edition.ass"
}

New-Item -ItemType Directory -Path builds -Force | Out-Null
New-Item -ItemType Directory -Path "$dir/font" -Force | Out-Null
Get-ChildItem assets/fonts -Filter *.ttf | Copy-Item -Destination "$dir/font"
foreach ($lang in @('FR','EN')) {
    if ($Edition -ne 'both' -and $lang -ne $Edition) { continue }
    $code=$lang.ToLowerInvariant()
    if ($lang -eq 'EN') {
        # Only shots with signs or an interface differ between languages.
        foreach ($n in (414..539 + 624..1439)) {
            $file=('{0:0000}.jpg' -f $n)
            Copy-Item -LiteralPath "$dir/fr/$file" -Destination "$dir/en/$file"
        }
    }
    $video="builds/Stargate-RTS-$lang.mp4"
    $isEn=$lang -eq 'EN'
    Write-Titles $lang
    $filter="scale=1920:1080:in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p,eq=contrast=1.04:saturation=1.105,ass=$dir/titles-$lang.ass"+":fontsdir=$dir/font,fade=t=in:st=0:d=0.24,fade=t=out:st=59.53:d=0.46"
    $title=Label 'Stargate Expédition | Bande-annonce RTS' 'Stargate Expedition | RTS Trailer'
    $info=Label 'Captures de jeu et scènes mises en place dans Godot.' 'Gameplay and staged in-engine footage.'
    $info+=' Chest of Adventure – Eldritch Grim (CC0).'
    $src=@('-framerate',$rate,'-start_number',0,'-i',"$dir/$code/%04d.jpg")
    if ($Preview) {
        $pick='select='''+((@(25,94,183,258,334,504,655,779,862,912,1020,1390) | ForEach-Object {"eq(n,$_)"} ) -join '+')+''''
        & $ff -y -v warning @src -vf "$pick,$filter,scale=476:268,tile=3x4:padding=2" -frames:v 1 -q:v 2 -update 1 "$dir/proof-$lang.jpg"
    } else {
        $options=@('-t',$seconds,'-vf',$filter,'-colorspace','bt709','-color_range','tv','-color_primaries','bt709','-color_trc','bt709',
            '-c:v','libx264','-preset','fast','-threads','10','-crf','17','-maxrate','20M','-bufsize','34M','-c:a','aac','-ar','48000',
            '-ac','2','-b:a','192k','-movflags','+faststart','-metadata',"title=$title",'-metadata',"comment=$info")
        & $ff -nostdin -y -loglevel error @src -i $score @options $video
    }
    if ($LASTEXITCODE) { throw "Encoding failed for $lang" }
    if (!$Preview) { Get-Item -LiteralPath $video | Format-List FullName,Length }
}
