defmodule GridMediaManagerWeb.FilmLabLive do
  use GridMediaManagerWeb, :live_view

  @grid "https://rationalgrid.ai/g/borges-and-infinity-9d9c28?node=12"
  @captions %{
    "diary" => """
    You miss the 8.15 tomorrow. It says so in your diary.

    Imagine finding it in Jorge Luis Borges’s Library of Babel. Every possible book of a fixed length is there. Somewhere on the shelves is another diary that gets your past just as right. In that one, you catch the train.

    Now suppose someone you trust put the first diary on your desk. Would you set your alarm earlier?

    Open the RationalGrid discussion about finding truth in all that noise. Add one thing you’d need to know about whoever chose the book.

    #{@grid}
    """,
    "proof" => """
    “The train left at 8.15.” A witness writes it down. A machine typing at random produces the same sentence. Both happen to be right.

    We imagined this puzzle after reading Jorge Luis Borges’s The Library of Babel. Try changing one detail. If the train had been late, the witness might have written something different. The machine had no way to tell.

    Where does that leave an AI answer? Open the RationalGrid discussion and challenge the comparison with the typewriter.

    #{@grid}
    """
  }

  @cuts [
    {"diary", "A", "Short story", "Who wrote tomorrow?"},
    {"proof", "B", "Video essay", "Truth by accident"},
    {"original", "C", "Original slideshow", "Borges’s library"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    cuts =
      for {id, letter, genre, title} <- @cuts do
        data = read_json(id)

        %{
          id: id,
          letter: letter,
          genre: genre,
          title: title,
          caption: @captions[id],
          seconds: round(data["seconds"]),
          transcript: Enum.join(data["transcript"], " ")
        }
      end

    sources = read_json("sources") |> Enum.sort_by(fn {_, source} -> source["credit"] end)

    {:ok,
     socket
     |> assign(:grid_url, @grid)
     |> assign(:page_title, "Borges in three cuts")
     |> stream(:cuts, cuts, dom_id: &"cut-#{&1.id}")
     |> stream(:sources, sources, dom_id: fn {id, _} -> "source-#{id}" end)}
  end

  defp read_json(name) do
    :grid_media_manager
    |> Application.app_dir("priv/experiments/borges/#{name}.json")
    |> File.read!()
    |> Jason.decode!()
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <section id="film-lab" class="min-h-screen bg-[#101112] px-5 py-8 text-stone-100 sm:px-7">
        <div class="mx-auto max-w-sm sm:max-w-[min(68rem,110svh)]">
          <header class="mb-6 flex flex-wrap items-end justify-between gap-3">
            <div>
              <p class="text-xs font-semibold uppercase tracking-[0.2em] text-[#deff60]">
                Film experiment · Review only
              </p>
              <h1 class="mt-2 font-serif text-4xl tracking-tight sm:text-5xl">
                Borges in three cuts
              </h1>
            </div>
            <p class="max-w-xs text-sm leading-5 text-stone-300">
              Which opening makes you stay? Which question stays with you afterwards?
            </p>
          </header>
          <div
            id="film-comparison"
            phx-hook="FilmComparison"
            phx-update="stream"
            class="grid items-start gap-9 sm:grid-cols-3 sm:gap-5"
          >
            <article :for={{dom_id, cut} <- @streams.cuts} id={dom_id} class="min-w-0">
              <div class="mb-3 flex items-center justify-between gap-1 text-xs font-medium text-stone-300">
                <p><span class="mr-2 font-mono text-[#deff60]">{cut.letter}</span>{cut.genre}</p>
                <span class="font-mono">{cut.seconds}s</span>
              </div>
              <video
                id={"film-#{cut.id}"}
                aria-label={cut.title}
                controls
                playsinline
                preload="none"
                poster={~p"/experiments/borges/media/#{cut.id <> ".jpg"}"}
                src={~p"/experiments/borges/media/#{cut.id <> ".mp4"}"}
                width="1080"
                height="1920"
                class="aspect-[9/16] w-full rounded-xl bg-black ring-1 ring-white/10"
              >
              </video>
              <div class="mt-3 flex items-start justify-between gap-2">
                <h2 class="text-base font-semibold tracking-tight">{cut.title}</h2>
                <a
                  id={"download-#{cut.id}"}
                  href={~p"/experiments/borges/media/#{cut.id <> ".mp4"}"}
                  download={"rationalgrid-borges-#{cut.id}.mp4"}
                  aria-label={"Download #{cut.title}"}
                  class="rounded-md p-1 text-stone-400 transition hover:bg-white/10 hover:text-white"
                >
                  <.icon name="hero-arrow-down-tray" class="size-5" />
                </a>
              </div>
              <details id={"transcript-#{cut.id}"} class="text-sm leading-6 text-stone-300">
                <summary class="cursor-pointer text-stone-400 transition hover:text-white">
                  Transcript
                </summary>
                <p class="mt-2">{cut.transcript}</p>
              </details>
              <details
                :if={cut.caption}
                id={"caption-#{cut.id}"}
                class="mt-1 text-sm leading-6 text-stone-300"
              >
                <summary class="cursor-pointer text-stone-400 transition hover:text-white">
                  Draft post caption
                </summary>
                <p class="mt-2 whitespace-pre-line wrap-anywhere">{cut.caption}</p>
                <button
                  type="button"
                  id={"copy-caption-#{cut.id}"}
                  phx-hook="CopyToClipboard"
                  data-copy-text={cut.caption}
                  class="mt-3 font-medium text-[#deff60] hover:underline"
                >
                  Copy caption
                </button>
              </details>
            </article>
          </div>
          <footer class="mt-7 border-t border-white/15 pt-5 text-sm leading-6 text-stone-300">
            <a
              id="borges-grid"
              class="font-semibold text-[#deff60] hover:underline"
              href={@grid_url}
              target="_blank"
              rel="noreferrer"
            >
              Explore Borges and infinity on RationalGrid
              <.icon name="hero-arrow-up-right" class="size-4" />
            </a>
            <details class="mt-2 max-w-3xl">
              <summary class="cursor-pointer transition hover:text-white">
                About the films and credits
              </summary>
              <p class="mt-3">
                Borges imagined the library. We invented the diaries, train and witness to ask what makes a true statement worth believing. Cuts A and B use locally synthesised Kokoro voices and an original score.
              </p>
              <p class="mt-2">
                <a
                  class="underline"
                  href="https://commons.wikimedia.org/wiki/File:Jorge_Luis_Borges_1951,_by_Grete_Stern.jpg"
                >
                  Grete Stern’s 1951 portrait of Borges
                </a>
                appears in B. The original cover uses <a
                  class="underline"
                  href="https://www.pexels.com/photo/modern-library-bookshelves-perspective-37700271/"
                >jc Qi’s library photograph</a>.
              </p>
              <h3 class="mt-3 font-medium">Footage and train audio from Pexels</h3>
              <ul id="film-sources" phx-update="stream" class="mt-2 grid gap-x-3 sm:grid-cols-3">
                <li :for={{id, {ref, source}} <- @streams.sources} id={id}>
                  <a href={source["url"]} class="hover:underline" target="_blank" rel="noreferrer">
                    {source["credit"]} <span class="text-xs text-stone-400">#{ref}</span>
                  </a>
                </li>
              </ul>
            </details>
          </footer>
        </div>
      </section>
    </Layouts.app>
    """
  end
end
