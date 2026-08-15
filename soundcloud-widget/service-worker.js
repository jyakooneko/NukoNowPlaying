const LOCAL_SERVER =
    "http://127.0.0.1:8765/track";//ポートの設定が違ったら変えてください


const artworkCache =
    new Map();


const artworkPromises =
    new Map();


let lastSentState = "";


let sending = false;


let pendingTrack = null;


// --------------------------------------------------
// Artwork URL upgrade
// --------------------------------------------------

function upgradeArtworkURL(url) {

    if (!url) {
        return "";
    }

    try {

        const decoded =
            decodeURIComponent(url);

        return decoded.replace(
            /-t\d+x\d+\./,
            "-t500x500."
        );

    } catch {

        return url;
    }
}


// --------------------------------------------------
// Get artwork from SoundCloud track page
// --------------------------------------------------

async function getArtworkFromTrackPage(
    trackURL
) {

    console.log(
        "[NukoNowPlaying SW] fetching artwork page:",
        trackURL
    );

    if (!trackURL) {
        return "";
    }


    if (
        artworkCache.has(
            trackURL
        )
    ) {

        return (
            artworkCache.get(
                trackURL
            ) || ""
        );
    }


    if (
        artworkPromises.has(
            trackURL
        )
    ) {

        return artworkPromises.get(
            trackURL
        );
    }


    const promise =
        fetch(
            trackURL,
            {
                method: "GET",
                credentials: "include",
                cache: "force-cache"
            }
        )
        .then(response => {

            if (!response.ok) {

                throw new Error(
                    `HTTP ${response.status}`
                );
            }

            return response.text();
        })
        .then(html => {

            const parser =
                new DOMParser();

            const doc =
                parser.parseFromString(
                    html,
                    "text/html"
                );


            const meta =
                doc.querySelector(
                    'meta[property="og:image"], meta[name="og:image"]'
                );


            const ogImage =
                meta?.getAttribute(
                    "content"
                );


            if (!ogImage) {

                artworkCache.set(
                    trackURL,
                    ""
                );

                return "";
            }


            const artworkURL =
                upgradeArtworkURL(
                    ogImage
                );


            artworkCache.set(
                trackURL,
                artworkURL
            );


            console.log(
                "[NukoNowPlaying SW] artwork:",
                artworkURL
            );


            return artworkURL;
        })
        .catch(error => {

            console.warn(
                "[NukoNowPlaying SW] artwork fetch failed:",
                error
            );


            artworkCache.set(
                trackURL,
                ""
            );


            return "";
        })
        .finally(() => {

            artworkPromises.delete(
                trackURL
            );
        });


    artworkPromises.set(
        trackURL,
        promise
    );


    return promise;
}


// --------------------------------------------------
// Send to macOS app
// --------------------------------------------------

async function sendTrack(track) {

    console.log(
        "[NukoNowPlaying SW] artwork lookup:",
        track.trackURL
    );

    const artworkURL =
        track.artworkURL ||
        await getArtworkFromTrackPage(
            track.trackURL
        );


    const finalTrack = {

        title:
            track.title,

        artist:
            track.artist,

        artworkURL:
            artworkURL,

        trackURL:
            track.trackURL,

        isPlaying:
            track.isPlaying
    };


    const state =
        JSON.stringify(
            finalTrack
        );


    if (
        state === lastSentState
    ) {

        return;
    }


    lastSentState =
        state;


    console.log(
        "[NukoNowPlaying SW] sending:",
        finalTrack
    );


    try {

        const response =
            await fetch(
                LOCAL_SERVER,
                {
                    method: "POST",

                    headers: {
                        "Content-Type":
                            "application/json"
                    },

                    body:
                        JSON.stringify(
                            finalTrack
                        )
                }
            );


        const body =
            await response.text();


        console.log(
            "[NukoNowPlaying SW] localhost response:",
            response.status,
            body
        );

    } catch (error) {

        console.error(
            "[NukoNowPlaying SW] localhost error:",
            error
        );

        // 次のupdateで再送できるようにする
        lastSentState = "";
    }
}


// --------------------------------------------------
// Queue
// --------------------------------------------------

chrome.runtime.onMessage.addListener(
    (message) => {

        if (
            message?.type !==
            "SOUNDCLOUD_TRACK"
        ) {

            return;
        }


        const track = {

            title:
                typeof message.title === "string"
                    ? message.title.slice(
                        0,
                        500
                    )
                    : "",

            artist:
                typeof message.artist === "string"
                    ? message.artist.slice(
                        0,
                        500
                    )
                    : "",

            artworkURL:
                typeof message.artworkURL === "string"
                    ? message.artworkURL.slice(
                        0,
                        2000
                    )
                    : "",

            trackURL:
                typeof message.trackURL === "string"
                    ? message.trackURL.slice(
                        0,
                        2000
                    )
                    : "",

            isPlaying:
                message.isPlaying === true
        };


        console.log(
            "[NukoNowPlaying SW] received:",
            track
        );


        pendingTrack =
            track;


        if (sending) {
            return;
        }


        sending = true;


        (async () => {

            try {

                while (
                    pendingTrack
                ) {

                    const nextTrack =
                        pendingTrack;

                    pendingTrack =
                        null;


                    await sendTrack(
                        nextTrack
                    );
                }

            } finally {

                sending =
                    false;
            }

        })();
    }
);