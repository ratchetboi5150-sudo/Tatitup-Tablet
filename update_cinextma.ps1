$htmlPath = "c:/Users/TATITUP/Desktop/New folder (2)/tatitup-tablet/html/home/index.html"
$content = Get-Content $htmlPath -Raw

# 1. Update CSS
$newCss = @"
        /* ---------------- APP 2: cinextma CONTENT ---------------- */
        .cinextma-workspace {
            flex: 1;
            display: flex;
            flex-direction: column;
            background-color: #0D0C0F;
            overflow: hidden;
            position: relative;
            font-family: 'Poppins', 'Outfit', sans-serif;
        }

        /* cinextma Sidebar / Top Navigation */
        .cinextma-header {
            height: 64px;
            background-color: rgba(13, 12, 15, 0.7);
            backdrop-filter: blur(16px);
            -webkit-backdrop-filter: blur(16px);
            border-bottom: 1px solid rgba(255, 255, 255, 0.05);
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding: 0 25px;
            z-index: 50;
            position: absolute;
            top: 0;
            left: 0;
            width: 100%;
        }

        .cinextma-logo-text {
            font-family: 'Outfit', sans-serif;
            font-size: 22px;
            font-weight: 800;
            display: flex;
            align-items: center;
            gap: 6px;
            letter-spacing: -0.5px;
        }
        
        .cinextma-logo-text span {
            background: linear-gradient(90deg, #006FEE 0%, #005BC4 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
        }

        .cinextma-logo-text .play-dot {
            width: 8px;
            height: 8px;
            background-color: #006FEE;
            border-radius: 50%;
            box-shadow: 0 0 10px rgba(0, 111, 238, 0.5);
        }

        .cinextma-tabs {
            display: flex;
            gap: 5px;
        }

        .cinextma-tab {
            padding: 8px 16px;
            border-radius: 12px;
            font-size: 13px;
            font-weight: 600;
            color: #a1a1aa;
            cursor: pointer;
            transition: all 0.2s ease;
            background: transparent;
            border: none;
        }

        .cinextma-tab:hover {
            color: #fff;
            background: rgba(255,255,255,0.05);
        }

        .cinextma-tab.active {
            color: #fff;
            background: #006FEE;
            box-shadow: 0 4px 14px 0 rgba(0,111,238,0.39);
        }

        /* cinextma Dashboard / Movies browse */
        .cinextma-dashboard {
            flex: 1;
            display: flex;
            flex-direction: column;
            overflow-y: auto;
            padding-top: 64px; /* offset for absolute header */
            padding-bottom: 30px;
        }

        .cinextma-dashboard.hidden {
            display: none;
        }

        /* Spotlight Hero Banner */
        .cinextma-hero {
            height: 380px;
            background: linear-gradient(0deg, #0D0C0F 0%, rgba(13, 12, 15, 0.2) 60%, transparent 100%),
                        url('https://images.unsplash.com/photo-1534447677768-be436bb09401?q=80&w=1000&auto=format&fit=crop') center center;
            background-size: cover;
            position: relative;
            display: flex;
            flex-direction: column;
            justify-content: flex-end;
            padding: 40px 30px;
            margin-bottom: 10px;
        }

        .cinextma-hero-category {
            font-size: 12px;
            font-weight: 700;
            color: #006FEE;
            text-transform: uppercase;
            letter-spacing: 2px;
            margin-bottom: 8px;
        }

        .cinextma-hero-title {
            font-size: 36px;
            font-weight: 900;
            margin-bottom: 12px;
            letter-spacing: -1px;
            color: #fff;
            text-shadow: 0 2px 10px rgba(0,0,0,0.8);
        }

        .cinextma-hero-desc {
            font-size: 13px;
            color: rgba(255,255,255,0.8);
            max-width: 500px;
            line-height: 1.5;
            margin-bottom: 20px;
            text-shadow: 0 1px 4px rgba(0,0,0,0.8);
        }

        .cinextma-hero-btn {
            align-self: flex-start;
            background-color: #006FEE;
            color: #fff;
            font-size: 13px;
            font-weight: 600;
            padding: 12px 24px;
            border-radius: 12px;
            border: none;
            cursor: pointer;
            display: flex;
            align-items: center;
            gap: 8px;
            transition: transform 0.2s, background 0.2s, box-shadow 0.2s;
            box-shadow: 0 4px 14px 0 rgba(0,111,238,0.39);
        }

        .cinextma-hero-btn:hover {
            background-color: #005BC4;
            transform: translateY(-2px);
            box-shadow: 0 6px 20px 0 rgba(0,111,238,0.5);
        }

        /* Movie Row / Shelf */
        .movie-shelf {
            display: flex;
            flex-direction: column;
            gap: 16px;
            padding: 0 30px;
            margin-bottom: 35px;
        }

        .shelf-title {
            font-size: 18px;
            font-weight: 700;
            color: #fff;
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .shelf-title::before {
            content: '';
            width: 4px;
            height: 18px;
            background-color: #006FEE;
            border-radius: 4px;
        }

        .shelf-cards {
            display: flex;
            gap: 16px;
            overflow-x: auto;
            padding-bottom: 15px;
            padding-top: 5px;
        }

        .movie-card {
            width: 150px;
            flex-shrink: 0;
            cursor: pointer;
            display: flex;
            flex-direction: column;
            gap: 10px;
            transition: transform 0.25s cubic-bezier(0.4, 0, 0.2, 1);
        }

        .movie-card:hover {
            transform: translateY(-6px) scale(1.02);
        }

        .movie-poster-box {
            height: 225px;
            border-radius: 16px;
            background: #18181b;
            position: relative;
            overflow: hidden;
            box-shadow: 0 10px 20px rgba(0,0,0,0.4);
            border: 1px solid rgba(255,255,255,0.05);
            transition: box-shadow 0.3s, border-color 0.3s;
        }

        .movie-card:hover .movie-poster-box {
            border-color: rgba(0,111,238,0.5);
            box-shadow: 0 12px 25px rgba(0,111,238,0.2);
        }

        .movie-poster-img {
            width: 100%;
            height: 100%;
            object-fit: cover;
            transition: transform 0.4s ease;
        }

        .movie-card:hover .movie-poster-img {
            transform: scale(1.05);
        }

        .movie-info {
            display: flex;
            flex-direction: column;
            gap: 4px;
        }

        .movie-card-title {
            font-size: 13px;
            font-weight: 600;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
            color: #fff;
        }

        .movie-card-meta {
            font-size: 11px;
            color: #a1a1aa;
            display: flex;
            justify-content: space-between;
        }

        /* Custom Stream Link View */
        .cinextma-stream-input-view {
            flex: 1;
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            padding: 30px;
            display: none;
            background: #0D0C0F;
        }

        .cinextma-stream-input-view.active {
            display: flex;
        }

        .stream-panel {
            max-width: 500px;
            width: 100%;
            background: #18181b;
            border: 1px solid rgba(255, 255, 255, 0.05);
            border-radius: 24px;
            padding: 40px;
            text-align: center;
            box-shadow: 0 20px 40px rgba(0,0,0,0.6);
        }

        .stream-panel-title {
            font-size: 22px;
            font-weight: 700;
            color: #fff;
            margin-bottom: 12px;
        }

        .stream-panel-desc {
            font-size: 13px;
            color: #a1a1aa;
            line-height: 1.5;
            margin-bottom: 24px;
        }

        .stream-input-box {
            width: 100%;
            height: 48px;
            background-color: #27272a;
            border: 2px solid transparent;
            border-radius: 12px;
            padding: 0 16px;
            color: #fff;
            font-size: 14px;
            margin-bottom: 20px;
            outline: none;
            transition: border-color 0.2s, background-color 0.2s;
        }

        .stream-input-box:focus {
            background-color: #18181b;
            border-color: #006FEE;
        }

        .stream-panel-btn {
            width: 100%;
            height: 48px;
            background-color: #006FEE;
            color: #fff;
            border: none;
            border-radius: 12px;
            font-size: 14px;
            font-weight: 600;
            cursor: pointer;
            transition: background 0.2s, transform 0.1s, box-shadow 0.2s;
            box-shadow: 0 4px 14px 0 rgba(0,111,238,0.39);
        }

        .stream-panel-btn:hover {
            background-color: #005BC4;
        }

        .stream-panel-btn:active {
            transform: scale(0.98);
        }

        /* ---------------- cinextma CINEMA PLAYER VIEW ---------------- */
        .cinextma-player-view {
            flex: 1;
            display: none;
            flex-direction: column;
            background-color: #000000;
            position: relative;
        }

        .cinextma-player-view.active {
            display: flex;
        }

        .player-hud-header {
            position: absolute;
            top: 25px;
            left: 30px;
            right: 30px;
            z-index: 100;
            display: flex;
            justify-content: space-between;
            pointer-events: none;
            opacity: 1;
            transition: opacity 0.3s ease;
        }

        .player-game-title {
            background: rgba(13, 12, 15, 0.7);
            backdrop-filter: blur(8px);
            border: 1px solid rgba(255, 255, 255, 0.1);
            padding: 10px 20px;
            border-radius: 12px;
            font-size: 13px;
            font-weight: 600;
            color: #fff;
            pointer-events: auto;
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .player-game-title::before {
            content: '';
            width: 8px;
            height: 8px;
            background-color: #006FEE;
            border-radius: 50%;
            animation: pulseAnim 2s infinite;
        }

        .player-exit-btn {
            background: rgba(243, 18, 96, 0.9);
            color: #ffffff;
            font-size: 12px;
            font-weight: 600;
            padding: 10px 20px;
            border-radius: 12px;
            cursor: pointer;
            pointer-events: auto;
            transition: all 0.2s;
            border: none;
        }

        .player-exit-btn:hover {
            background: #f31260;
            transform: translateY(-2px);
            box-shadow: 0 4px 14px 0 rgba(243,18,96,0.4);
        }

        .cinextma-media-container {
            width: 100%;
            height: 100%;
            position: relative;
            display: flex;
            justify-content: center;
            align-items: center;
        }

        video, .player-iframe {
            width: 100%;
            height: 100%;
            object-fit: contain;
            background-color: #000000;
            border: none;
        }

        /* Custom Neon Cinema Controls HUD */
        .player-hud-controls {
            position: absolute;
            bottom: 30px;
            left: 30px;
            right: 30px;
            z-index: 100;
            background: rgba(13, 12, 15, 0.8);
            backdrop-filter: blur(12px);
            border: 1px solid rgba(255, 255, 255, 0.1);
            padding: 15px 25px;
            border-radius: 16px;
            display: flex;
            flex-direction: column;
            gap: 12px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.6);
            opacity: 1;
            transition: opacity 0.3s ease;
        }

        /* Timeline bar */
        .progress-container {
            width: 100%;
            height: 6px;
            background-color: rgba(255, 255, 255, 0.2);
            border-radius: 3px;
            cursor: pointer;
            position: relative;
        }

        .progress-bar-filled {
            height: 100%;
            width: 0%;
            background-color: #006FEE;
            border-radius: 3px;
            position: relative;
        }

        .progress-handle {
            position: absolute;
            right: -8px;
            top: -5px;
            width: 16px;
            height: 16px;
            border-radius: 50%;
            background-color: #ffffff;
            box-shadow: 0 0 8px rgba(0,111,238,0.8);
            display: none;
        }

        .progress-container:hover .progress-handle {
            display: block;
        }

        .controls-toolbar {
            display: flex;
            justify-content: space-between;
            align-items: center;
        }

        .toolbar-left, .toolbar-right {
            display: flex;
            align-items: center;
            gap: 20px;
        }

        .control-btn {
            background: transparent;
            border: none;
            color: #ffffff;
            cursor: pointer;
            opacity: 0.8;
            transition: opacity 0.2s, transform 0.1s, color 0.2s;
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .control-btn:hover {
            opacity: 1;
            color: #006FEE;
        }

        .control-btn:active {
            transform: scale(0.9);
        }

        .time-hud {
            font-size: 13px;
            font-weight: 500;
            color: #a1a1aa;
        }

        .volume-container {
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .volume-slider {
            width: 80px;
            height: 4px;
            background-color: rgba(255, 255, 255, 0.2);
            border-radius: 2px;
            cursor: pointer;
            position: relative;
        }

        .volume-bar-filled {
            height: 100%;
            width: 80%;
            background-color: #ffffff;
            border-radius: 2px;
        }

        /* Theater Mode Overlay */
        .theater-dim-overlay {
            position: fixed;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            background-color: #000000;
            z-index: 45;
            opacity: 0;
            pointer-events: none;
            transition: opacity 0.5s ease;
        }

        .theater-dim-overlay.dimmed {
            opacity: 0.98;
            pointer-events: auto;
        }
"@

$htmlReplacement = @"
            <!-- cinextma Top Bar -->
            <div class="cinextma-header">
                <div class="cinextma-logo-text">
                    <span>CINEXTMA</span>
                    <div class="play-dot"></div>
                </div>
                <div class="cinextma-tabs">
                    <button class="cinextma-tab active" id="tab-movies" onclick="switchcinextmaTab('movies')">Home</button>
                    <button class="cinextma-tab" id="tab-stream" onclick="switchcinextmaTab('stream')">Stream</button>
                </div>
            </div>

            <!-- Library View -->
            <div class="cinextma-dashboard" id="cinextma_dashboard">
                
                <!-- Spotlight Featured Hero -->
                <div class="cinextma-hero" onclick="playMovie('Dune: Part Two', 'https://assets.mixkit.co/videos/preview/mixkit-cinematic-shot-of-a-helicopter-flying-over-city-40286-large.mp4')">
                    <div class="cinextma-hero-category">Now Streaming</div>
                    <div class="cinextma-hero-title">DUNE: PART TWO</div>
                    <div class="cinextma-hero-desc">Paul Atreides unites with Chani and the Fremen while on a warpath of revenge against the conspirators who destroyed his family.</div>
                    <button class="cinextma-hero-btn">
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor"><path d="M8 5v14l11-7z"/></svg>
                        Watch Trailer
                    </button>
                </div>

                <!-- Horizontal Shelves -->
                <div class="movie-shelf">
                    <div class="shelf-title">Continue Your Journey</div>
                    <div class="shelf-cards">
                        
                        <div class="movie-card" onclick="playMovie('Oppenheimer', 'https://assets.mixkit.co/videos/preview/mixkit-car-chase-in-the-fog-at-night-42289-large.mp4')">
                            <div class="movie-poster-box">
                                <img src="https://image.tmdb.org/t/p/w500/8Gxv8gSFCU0XGDykEGv7zR1n2ua.jpg" class="movie-poster-img" alt="Oppenheimer">
                            </div>
                            <div class="movie-info">
                                <span class="movie-card-title">Oppenheimer</span>
                                <div class="movie-card-meta"><span>Thriller</span><span>3h</span></div>
                            </div>
                        </div>

                        <div class="movie-card" onclick="playMovie('Interstellar', 'https://assets.mixkit.co/videos/preview/mixkit-futuristic-robot-head-moving-in-dark-42934-large.mp4')">
                            <div class="movie-poster-box">
                                <img src="https://image.tmdb.org/t/p/w500/gEU2QlsUUQZnSnj1j613mZf0K1S.jpg" class="movie-poster-img" alt="Interstellar">
                            </div>
                            <div class="movie-info">
                                <span class="movie-card-title">Interstellar</span>
                                <div class="movie-card-meta"><span>Sci-Fi</span><span>2h 49m</span></div>
                            </div>
                        </div>

                        <div class="movie-card" onclick="playMovie('The Batman', 'https://assets.mixkit.co/videos/preview/mixkit-vintage-projector-running-in-the-dark-41712-large.mp4')">
                            <div class="movie-poster-box">
                                <img src="https://image.tmdb.org/t/p/w500/74xTEgt7R36Fpooo50r9T25onhq.jpg" class="movie-poster-img" alt="The Batman">
                            </div>
                            <div class="movie-info">
                                <span class="movie-card-title">The Batman</span>
                                <div class="movie-card-meta"><span>Action</span><span>2h 56m</span></div>
                            </div>
                        </div>

                    </div>
                </div>

                <!-- Shelf 2 -->
                <div class="movie-shelf">
                    <div class="shelf-title">Trending Movies</div>
                    <div class="shelf-cards">
                        
                        <div class="movie-card" onclick="playMovie('Spider-Man: Across the Spider-Verse', 'https://assets.mixkit.co/videos/preview/mixkit-futuristic-astronaut-walking-on-alien-planet-41804-large.mp4')">
                            <div class="movie-poster-box">
                                <img src="https://image.tmdb.org/t/p/w500/8Vt6mWEReuy4Of61Lnj5Xj704m8.jpg" class="movie-poster-img" alt="Spider-Man">
                            </div>
                            <div class="movie-info">
                                <span class="movie-card-title">Spider-Man: Across the...</span>
                                <div class="movie-card-meta"><span>Animation</span><span>2h 20m</span></div>
                            </div>
                        </div>

                        <div class="movie-card" onclick="playMovie('John Wick: Chapter 4', 'https://assets.mixkit.co/videos/preview/mixkit-blossom-on-a-japanese-cherry-tree-43180-large.mp4')">
                            <div class="movie-poster-box">
                                <img src="https://image.tmdb.org/t/p/w500/vZloFAK7NmvMGKE7VkF5UHaz0I.jpg" class="movie-poster-img" alt="John Wick">
                            </div>
                            <div class="movie-info">
                                <span class="movie-card-title">John Wick: Chapter 4</span>
                                <div class="movie-card-meta"><span>Action</span><span>2h 49m</span></div>
                            </div>
                        </div>

                    </div>
                </div>

            </div>
"@

# Regex replace CSS
$content = $content -replace '(?s)/\* ---------------- APP 2: cinextma CONTENT ---------------- \*/.*?(?=\/\* ---------------- APP 3: ANDROID SETTINGS APP ---------------- \*/)', ($newCss + "`r`n`r`n        ")

# Regex replace HTML
$content = $content -replace '(?s)<!-- cinextma Top Bar -->.*?<!-- Custom Direct Streaming View -->', ($htmlReplacement + "`r`n`r`n            <!-- Custom Direct Streaming View -->")

Set-Content $htmlPath $content
