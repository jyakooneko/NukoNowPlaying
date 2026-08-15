console.log("[NukoNowPlaying] content script loaded");

let lastState = "";


// --------------------------------------------------
// Artwork cache
// --------------------------------------------------

// 曲URL -> artwork URL
const artworkCache = new Map();


// --------------------------------------------------
// Player detection
// --------------------------------------------------

function getPlayer() {

    return (
        document.querySelector(
            ".playbackSoundBadge"
        ) ||

        document.querySelector(
            ".playControls__soundBadge"
        ) ||

        document.querySelector(
            ".playControls"
        )
    );
}


// --------------------------------------------------
// Track title
// --------------------------------------------------

function getTitleLink(player) {

    return (
        player?.querySelector(
            ".playbackSoundBadge__titleLink"
        ) ||

        document.querySelector(
            ".playbackSoundBadge__titleLink"
        )
    );
}


// --------------------------------------------------
// Artist
// --------------------------------------------------

function getArtistLink(player) {

    return (
        player?.querySelector(
            ".playbackSoundBadge__lightLink"
        ) ||

        document.querySelector(
            ".playbackSoundBadge__lightLink"
        )
    );
}


// --------------------------------------------------
// Artwork URL helpers
// --------------------------------------------------

function upgradeArtworkURL(url) {

    if (!url) {
        return "";
    }

    try {

        const decoded =
            decodeURIComponent(url);

        // SoundCloudの小さい画像を
        // t500x500 に変更
        return decoded.replace(
            /-t\d+x\d+\./,
            "-t500x500."
        );

    } catch {

        return url;
    }
}


function extractBackgroundURL(backgroundImage) {

    if (!backgroundImage) {
        return "";
    }

    const match =
        backgroundImage.match(
            /url\(["']?(.*?)["']?\)/
        );

    if (!match?.[1]) {
        return "";
    }

    return upgradeArtworkURL(
        match[1]
    );
}


// --------------------------------------------------
// Artwork from a single element
// --------------------------------------------------

function getArtworkFromElement(element) {

    if (!element) {
        return "";
    }


    // 1. background-image
    const backgroundImage =
        element.style?.backgroundImage || "";


    const backgroundURL =
        extractBackgroundURL(
            backgroundImage
        );


    if (backgroundURL) {
        return backgroundURL;
    }


    // 2. getComputedStyle
    // inline styleではなくCSS側に
    // background-imageが設定されている場合
    try {

        const computed =
            window.getComputedStyle(
                element
            );

        const computedURL =
            extractBackgroundURL(
                computed.backgroundImage
            );

        if (computedURL) {
            return computedURL;
        }

    } catch {
        // 無視して次へ
    }


    // 3. img
    const image =
        element.querySelector?.(
            "img"
        );


    if (image) {

        // srcset
        const srcset =
            image.getAttribute(
                "srcset"
            );


        if (srcset) {

            const candidates =
                srcset
                    .split(",")
                    .map(item => {

                        const parts =
                            item
                                .trim()
                                .split(/\s+/);

                        return {

                            url:
                                parts[0],

                            width:
                                parseInt(
                                    parts[1]
                                        ?.replace("w", "")
                                ) || 0
                        };
                    })
                    .filter(
                        candidate =>
                            candidate.url
                    )
                    .sort(
                        (a, b) =>
                            b.width - a.width
                    );


            if (
                candidates.length > 0
            ) {

                return upgradeArtworkURL(
                    candidates[0].url
                );
            }
        }


        // src
        if (image.src) {

            return upgradeArtworkURL(
                image.src
            );
        }
    }


    return "";
}


// --------------------------------------------------
// Artwork from current SoundCloud player
// --------------------------------------------------

function getArtworkFromPlayer(
    player,
    title
) {

    // --------------------------------------------------
    // 1. まずplayer内部
    // --------------------------------------------------

    if (player) {

        const artwork =
            player.querySelector(
                ".sc-artwork"
            );


        if (artwork) {

            const artworkURL =
                getArtworkFromElement(
                    artwork
                );


            if (artworkURL) {

                console.log(
                    "[NukoNowPlaying] artwork from player:",
                    artworkURL
                );

                return artworkURL;
            }
        }
    }


    // --------------------------------------------------
    // 2. playbackSoundBadge内部
    // --------------------------------------------------

    const badge =
        document.querySelector(
            ".playbackSoundBadge"
        );


    if (badge) {

        const artwork =
            badge.querySelector(
                ".sc-artwork"
            );


        if (artwork) {

            const artworkURL =
                getArtworkFromElement(
                    artwork
                );


            if (artworkURL) {

                console.log(
                    "[NukoNowPlaying] artwork from sound badge:",
                    artworkURL
                );

                return artworkURL;
            }
        }
    }


    // --------------------------------------------------
    // 3. playControls内部
    // --------------------------------------------------

    const playControls =
        document.querySelector(
            ".playControls"
        );


    if (playControls) {

        const artworks =
            playControls.querySelectorAll(
                ".sc-artwork"
            );


        for (
            const artwork
            of artworks
        ) {

            // aria-labelが曲名を持っている場合、
            // 現在の曲と一致するものを優先
            const ariaLabel =
                (
                    artwork.getAttribute(
                        "aria-label"
                    ) || ""
                ).trim();


            if (
                title &&
                ariaLabel &&
                (
                    ariaLabel
                        .toLowerCase()
                        .includes(
                            title.toLowerCase()
                        ) ||
                    title
                        .toLowerCase()
                        .includes(
                            ariaLabel.toLowerCase()
                        )
                )
            ) {

                const artworkURL =
                    getArtworkFromElement(
                        artwork
                    );


                if (artworkURL) {

                    console.log(
                        "[NukoNowPlaying] artwork matched by title:",
                        artworkURL
                    );

                    return artworkURL;
                }
            }
        }


        // 曲名一致がなくても、
        // playControls内のsc-artworkを試す
        for (
            const artwork
            of artworks
        ) {

            const artworkURL =
                getArtworkFromElement(
                    artwork
                );


            if (artworkURL) {

                console.log(
                    "[NukoNowPlaying] artwork from playControls:",
                    artworkURL
                );

                return artworkURL;
            }
        }
    }


    // --------------------------------------------------
    // 4. ページ全体から .sc-artwork を探す
    //
    // SoundCloudのDOM構造が変わった場合の保険
    // --------------------------------------------------

    const artworks =
        document.querySelectorAll(
            ".sc-artwork"
        );


    for (
        const artwork
        of artworks
    ) {

        const ariaLabel =
            (
                artwork.getAttribute(
                    "aria-label"
                ) || ""
            ).trim();


        // 現在曲のタイトルを持つものを優先
        if (
            title &&
            ariaLabel &&
            (
                ariaLabel
                    .toLowerCase()
                    .includes(
                        title.toLowerCase()
                    ) ||
                title
                    .toLowerCase()
                    .includes(
                        ariaLabel.toLowerCase()
                    )
            )
        ) {

            const artworkURL =
                getArtworkFromElement(
                    artwork
                );


            if (artworkURL) {

                console.log(
                    "[NukoNowPlaying] artwork matched globally:",
                    artworkURL
                );

                return artworkURL;
            }
        }
    }


    // --------------------------------------------------
    // 5. preloadされた現在画像
    // --------------------------------------------------

    const preloads =
        document.querySelectorAll(
            'link[rel="preload"][as="image"]'
        );


    for (
        const preload
        of preloads
    ) {

        const srcset =
            preload.getAttribute(
                "imagesrcset"
            );


        if (!srcset) {
            continue;
        }


        const candidates =
            srcset
                .split(",")
                .map(item => {

                    const parts =
                        item
                            .trim()
                            .split(/\s+/);

                    return {

                        url:
                            parts[0],

                        width:
                            parseInt(
                                parts[1]
                                    ?.replace("w", "")
                            ) || 0
                    };
                })
                .filter(
                    candidate =>
                        candidate.url
                )
                .sort(
                    (a, b) =>
                        b.width - a.width
                );


        if (
            candidates.length > 0
        ) {

            const artworkURL =
                upgradeArtworkURL(
                    candidates[0].url
                );


            if (artworkURL) {

                console.log(
                    "[NukoNowPlaying] artwork from preload:",
                    artworkURL
                );

                return artworkURL;
            }
        }
    }


    console.warn(
        "[NukoNowPlaying] artwork not found"
    );


    return "";
}


// --------------------------------------------------
// Track information
// --------------------------------------------------

async function getTrackInfo() {

    const player =
        getPlayer();


    const titleLink =
        getTitleLink(
            player
        );


    const artistLink =
        getArtistLink(
            player
        );


    if (!titleLink) {
        return null;
    }


    // --------------------------------------------------
    // Title
    // --------------------------------------------------

    const title =
        (
            titleLink.getAttribute(
                "aria-label"
            ) ||

            titleLink.getAttribute(
                "title"
            ) ||

            titleLink.textContent ||

            ""
        )
        .replace(
            /^Current track:\s*/i,
            ""
        )
        .trim();


    // --------------------------------------------------
    // Artist
    // --------------------------------------------------

    const artist =
        (
            artistLink?.getAttribute(
                "title"
            ) ||

            artistLink?.textContent ||

            ""
        )
        .trim();


    if (!title) {
        return null;
    }


    // --------------------------------------------------
    // Track URL
    // --------------------------------------------------

    const trackURL =
        titleLink.href || "";


    // --------------------------------------------------
    // Artwork
    //
    // SoundCloudの現在のDOMから直接取得する。
    // 外部fetchはしない。
    // --------------------------------------------------

    let artworkURL = "";


    if (trackURL) {

        if (
            artworkCache.has(
                trackURL
            )
        ) {

            artworkURL =
                artworkCache.get(
                    trackURL
                ) || "";

        } else {

            artworkURL =
                getArtworkFromPlayer(
                    player,
                    title
                );


            artworkCache.set(
                trackURL,
                artworkURL
            );
        }

    } else {

        artworkURL =
            getArtworkFromPlayer(
                player,
                title
            );
    }


    // --------------------------------------------------
    // Playing state
    // --------------------------------------------------

    const playButton =
        document.querySelector(
            ".playControls__play"
        );


    const isPlaying =
        Boolean(
            playButton?.classList.contains(
                "playing"
            )
        );


    return {

        title,

        artist,

        artworkURL,

        trackURL,

        isPlaying
    };
}


// --------------------------------------------------
// Send to service worker
// --------------------------------------------------

function sendTrack(track) {

    try {

        chrome.runtime.sendMessage({

            type:
                "SOUNDCLOUD_TRACK",

            title:
                track.title,

            artist:
                track.artist,

            artworkURL:
                track.artworkURL,

            trackURL:
                track.trackURL,

            isPlaying:
                track.isPlaying
        });

    } catch (error) {

        // 拡張機能をリロードした直後などに
        // 古いcontent scriptが残っていると
        // "Extension context invalidated"
        // が出ることがある。
        console.warn(
            "[NukoNowPlaying] sendMessage failed:",
            error
        );
    }
}


// --------------------------------------------------
// Update
// --------------------------------------------------

let updateSerial = 0;

async function update() {

    const serial =
        ++updateSerial;


    const track =
        await getTrackInfo();


    // 古い非同期処理が後から戻ってきた場合は捨てる
    if (
        serial !== updateSerial
    ) {

        return;
    }


    console.log(
        "[NukoNowPlaying] detected:",
        track
    );


    if (!track) {

        return;
    }


    const state =
        JSON.stringify(
            track
        );


    if (
        state === lastState
    ) {

        return;
    }


    lastState =
        state;


    console.log(
        "[NukoNowPlaying] sending:",
        track
    );


    sendTrack(
        track
    );
}


// --------------------------------------------------
// DOM monitoring
// --------------------------------------------------

let observer = null;


function observePlayer() {

    if (observer) {

        observer.disconnect();

        observer = null;
    }


    const player =
        getPlayer();


    if (!player) {

        return;
    }


    observer =
        new MutationObserver(() => {

            // SoundCloudは曲変更時に
            // DOMを複数回書き換えるので
            // 少し待ってから読む
            setTimeout(
                update,
                80
            );
        });


    observer.observe(
        player,
        {
            childList: true,
            subtree: true,
            attributes: true,
            characterData: true
        }
    );
}


// --------------------------------------------------
// Initialization
// --------------------------------------------------

function initialize() {

    update();

    observePlayer();


    // プレイヤー自体が再生成される場合があるため
    // 1秒ごとに確認
    setInterval(
        () => {

            const player =
                getPlayer();


            if (player) {

                observePlayer();
            }


            update();

        },
        1000
    );
}


// --------------------------------------------------
// Start
// --------------------------------------------------

if (
    document.readyState ===
    "loading"
) {

    document.addEventListener(
        "DOMContentLoaded",
        initialize,
        {
            once: true
        }
    );

} else {

    initialize();
}