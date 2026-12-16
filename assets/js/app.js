// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//
// If you have dependencies that try to import CSS, esbuild will generate a separate `app.css` file.
// To load it, simply add a second `<link>` to your `root.html.heex` file.

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/grid_media_manager"
import topbar from "../vendor/topbar"
import {CanvasSlideRenderer} from "./canvas_slide_renderer"
import {CopyArticleHTML} from "./copy_article_html"

const systemTheme = () => window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light"

const setTheme = theme => {
  document.documentElement.setAttribute("data-theme-choice", theme)

  if (theme === "system") {
    localStorage.removeItem("phx:theme")
    document.documentElement.setAttribute("data-theme", systemTheme())
  } else {
    localStorage.setItem("phx:theme", theme)
    document.documentElement.setAttribute("data-theme", theme)
  }
}

setTheme(localStorage.getItem("phx:theme") || "system")
window.addEventListener("storage", event => {
  if (event.key === "phx:theme") setTheme(event.newValue || "system")
})
window.addEventListener("phx:set-theme", event => setTheme(event.target.dataset.phxTheme))
window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
  if (!localStorage.getItem("phx:theme")) setTheme("system")
})

const Hooks = {...colocatedHooks, CanvasSlideRenderer, CopyArticleHTML}

Hooks.FilmComparison = {
  mounted() {
    this.el.addEventListener("play", ({target}) => {
      this.el.querySelectorAll("video").forEach(player => {
        if (player !== target) player.pause()
      })
    }, true)
  }
}

Hooks.NarrationSwitch = {
  mounted() {
    const player = document.getElementById("film-waiter")
    const download = document.getElementById("download-waiter")
    this.el.addEventListener("click", event => {
      const choice = event.target.closest("button[data-src]")
      if (!choice || choice.getAttribute("aria-pressed") === "true") return

      const position = player.ended ? 0 : player.currentTime
      const playing = !player.paused && !player.ended
      const speed = player.playbackRate
      player.src = choice.dataset.src
      player.playbackRate = speed
      // A seek before metadata arrives sets the media's default playback position.
      if (position > 0) {
        player.preload = "metadata"
        player.currentTime = position
      }
      if (playing) player.play().catch(() => {}) // Native play stays available if autoplay is blocked.

      download.href = choice.dataset.src
      download.download = "rationalgrid-" + choice.dataset.file
      this.el.querySelectorAll("button").forEach(button => {
        button.setAttribute("aria-pressed", String(button === choice))
      })
    })
  }
}

Hooks.CopyToClipboard = {
  mounted() {
    this.originalText = this.el.textContent

    this.el.addEventListener("click", async () => {
      const source = this.el.dataset.copySource
        ? document.querySelector(this.el.dataset.copySource)
        : null
      const text = source?.value ?? this.el.dataset.copyText ?? ""

      try {
        await navigator.clipboard.writeText(text)
        this.el.textContent = this.el.dataset.copiedLabel || "Copied"

        if (this.el.dataset.draftId) {
          this.pushEvent("copied", {draft_id: this.el.dataset.draftId})
        }

        window.setTimeout(() => {
          this.el.textContent = this.originalText
        }, 1400)
      } catch (_error) {
        this.el.textContent = "Copy failed"

        window.setTimeout(() => {
          this.el.textContent = this.originalText
        }, 1400)
      }
    })
  },
}

Hooks.PreserveScrollPosition = {
  mounted() {
    this.step = this.el.dataset.step

    this.el.addEventListener("click", event => {
      if (!event.target.closest("#content-candidates button")) return

      this.restoreScroll(window.scrollY)
    }, true)
  },

  beforeUpdate() {
    this.scrollY = window.scrollY
  },

  updated() {
    const stepChanged = this.el.dataset.step !== this.step
    this.step = this.el.dataset.step

    if (stepChanged) {
      document.activeElement?.blur?.()
      this.scrollY = 0
      this.restoreScroll(0)
      return
    }

    if (typeof this.scrollY === "number") {
      this.restoreScroll(this.scrollY)
    }
  },

  restoreScroll(scrollY) {
    const restore = () => window.scrollTo({top: scrollY, left: 0, behavior: "instant"})

    restore()
    window.requestAnimationFrame(() => {
      restore()
      window.requestAnimationFrame(() => {
        restore()
        window.setTimeout(restore, 40)
      })
    })
  },
}

Hooks.PreventSelectionScroll = {
  mounted() {
    this.el.addEventListener("mousedown", event => event.preventDefault())
    this.el.addEventListener("click", () => this.el.blur())
  },
}

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: Hooks,
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

// The lines below enable quality of life phoenix_live_reload
// development features:
//
//     1. stream server logs to the browser console
//     2. click on elements to jump to their definitions in your code editor
//
if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    // Enable server log streaming to client.
    // Disable with reloader.disableServerLogs()
    reloader.enableServerLogs()

    // Open configured PLUG_EDITOR at file:line of the clicked element's HEEx component
    //
    //   * click with "c" key pressed to open at caller location
    //   * click with "d" key pressed to open at function component definition location
    let keyDown
    window.addEventListener("keydown", e => keyDown = e.key)
    window.addEventListener("keyup", e => keyDown = null)
    window.addEventListener("click", e => {
      if(keyDown === "c"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtCaller(e.target)
      } else if(keyDown === "d"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtDef(e.target)
      }
    }, true)

    window.liveReloader = reloader
  })
}
