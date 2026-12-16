defmodule GridMediaManagerWeb.FilmLabLive do
  use GridMediaManagerWeb, :live_view

  @grid "https://rationalgrid.ai/g/borges-and-infinity-9d9c28?node=12"
  @sartre_grid "https://rationalgrid.ai/g/in-being-and-nothingness-why-is-sartres-waiter-i-afdd57?node=2"
  @captions %{
    "waiter" => """
    How can a waiter pretend to be a waiter?

    In Being and Nothingness, Jean-Paul Sartre describes a man whose gestures seem just a little too precise. Imagine two thoughts behind that same performance.

    “I need this shift. The rent’s due.”
    “I’m a waiter. That’s all I could ever be.”

    The first recognises a real constraint. The second turns it into a verdict on every possible future. That’s the temptation Sartre calls bad faith.

    But a waiter might simply take pride in his work. Open the RationalGrid discussion and add the strongest objection you can to Sartre’s reading of the scene.

    #{@sartre_grid}
    """,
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

  @essays [
    {"waiter", "02", "Jean-Paul Sartre", "Just a waiter?"},
    {"proof", "01", "Jorge Luis Borges", "Truth by accident"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    essays? = socket.assigns.live_action == :essays
    selection = if essays?, do: @essays, else: @cuts
    title = if essays?, do: "Philosophy in a minute", else: "Borges in three cuts"

    cuts =
      for {id, letter, genre, title} <- selection do
        data = read_json(id)

        %{
          id: id,
          movie: if(id == "waiter", do: "waiter-cedar.mp4", else: id <> ".mp4"),
          letter: letter,
          genre: genre,
          title: title,
          caption: @captions[id],
          grid: if(id == "waiter", do: @sartre_grid, else: @grid),
          footage: Map.get(data, "footage", []),
          seconds: round(data["seconds"]),
          transcript: Enum.join(data["transcript"], " ")
        }
      end

    # The train sound is shared by the two Borges edits.
    ids = [18_972_213 | Enum.flat_map(cuts, & &1.footage)]

    sources =
      read_json("sources")
      |> Map.take(Enum.map(ids, &to_string/1))
      |> Enum.sort_by(fn {_, source} -> source["credit"] end)

    {:ok,
     socket
     |> assign(:grid_url, @grid)
     |> assign(:essays?, essays?)
     |> assign(:page_title, title)
     |> stream(:cuts, cuts, dom_id: &"cut-#{&1.id}")
     |> stream(:sources, sources, dom_id: fn {id, _} -> "source-#{id}" end)}
  end

  defp read_json(name) do
    :grid_media_manager
    |> Application.app_dir("priv/experiments/films/#{name}.json")
    |> File.read!()
    |> Jason.decode!()
  end

  defp media_url(:essays, file), do: ~p"/experiments/essays/media/#{file}"
  defp media_url(:index, file), do: ~p"/experiments/borges/media/#{file}"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <section id="film-lab" class="min-h-screen bg-[#101112] px-5 py-8 text-stone-100 sm:px-7">
        <div class={[
          "mx-auto max-w-sm",
          if(@essays?, do: "sm:max-w-[min(46rem,73svh)]", else: "sm:max-w-[min(68rem,110svh)]")
        ]}>
          <header class="mb-6 flex flex-wrap items-end justify-between gap-3">
            <div>
              <p class="text-xs font-semibold uppercase tracking-[0.2em] text-[#deff60]">
                {if @essays?, do: "Video essays", else: "Film experiment"} · Review only
              </p>
              <h1 class="mt-2 font-serif text-4xl tracking-tight sm:text-5xl">
                {@page_title}
              </h1>
            </div>
            <.link
              :if={@essays?}
              id="original-comparison"
              navigate={~p"/experiments/borges"}
              class="text-sm text-stone-300 transition hover:text-white hover:underline"
            >
              Compare the original Borges cuts <.icon name="hero-arrow-right" class="size-4" />
            </.link>
            <div :if={!@essays?} class="max-w-xs text-sm leading-5 text-stone-300">
              Which opening makes you stay? Which question stays with you afterwards?
              <.link
                id="video-essays"
                navigate={~p"/experiments/essays"}
                class="mt-2 block text-[#deff60] hover:underline"
              >
                Watch the video essays <.icon name="hero-arrow-right" class="size-4" />
              </.link>
            </div>
          </header>
          <div
            id="film-comparison"
            phx-hook="FilmComparison"
            phx-update="stream"
            class={[
              "grid items-start gap-9 sm:gap-5",
              if(@essays?, do: "sm:grid-cols-2", else: "sm:grid-cols-3")
            ]}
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
                poster={media_url(@live_action, cut.id <> ".jpg")}
                src={media_url(@live_action, cut.movie)}
                width="1080"
                height="1920"
                class="aspect-[9/16] w-full rounded-xl bg-black ring-1 ring-white/10"
              >
              </video>
              <div
                :if={cut.id == "waiter"}
                id="waiter-voices"
                phx-hook="NarrationSwitch"
                phx-update="ignore"
                class="mt-3"
              >
                <div
                  role="group"
                  aria-label="AI narrator"
                  class="flex gap-1 rounded-lg bg-white/10 p-1"
                >
                  <button
                    :for={
                      {name, file} <- [
                        {"OpenAI · Cedar", "waiter-cedar.mp4"},
                        {"Kokoro · George", "waiter.mp4"}
                      ]
                    }
                    type="button"
                    id={if(file == cut.movie, do: "voice-cedar", else: "voice-george")}
                    aria-controls="film-waiter"
                    aria-pressed={to_string(file == cut.movie)}
                    data-src={media_url(@live_action, file)}
                    data-file={file}
                    class="flex-1 rounded-md px-1 py-2 text-xs font-semibold text-stone-200 transition hover:bg-white/10 focus-visible:outline-2 focus-visible:outline-white aria-pressed:bg-[#deff60] aria-pressed:text-black"
                  >
                    {name}
                  </button>
                </div>
                <p class="mt-2 text-xs text-stone-400">
                  Switch AI voices at the current playback position.
                </p>
              </div>
              <div class="mt-3 flex items-start justify-between gap-2">
                <h2 class="text-base font-semibold tracking-tight">{cut.title}</h2>
                <a
                  id={"download-#{cut.id}"}
                  href={media_url(@live_action, cut.movie)}
                  download={"rationalgrid-#{cut.movie}"}
                  aria-label={"Download #{cut.title}"}
                  class="rounded-md p-1 text-stone-400 transition hover:bg-white/10 hover:text-white"
                >
                  <.icon name="hero-arrow-down-tray" class="size-5" />
                </a>
              </div>
              <a
                :if={@essays?}
                href={cut.grid}
                id={"grid-#{cut.id}"}
                class="mb-2 inline-block text-sm font-medium text-[#deff60] hover:underline"
                target="_blank"
                rel="noreferrer"
              >
                Explore the argument on RationalGrid
                <.icon name="hero-arrow-up-right" class="size-4" />
              </a>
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
              :if={!@essays?}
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
                <span :if={@essays?}>
                  The waiter’s two inner monologues are imagined for this film. The alternative AI narrators are OpenAI’s Cedar and Kokoro’s George.
                </span>
                Borges imagined the library. We invented the diaries, train and witness. The narrated Borges cuts use Kokoro voices. All the new films feature original music.
              </p>
              <p class="mt-2">
                <a
                  class="underline"
                  href="https://commons.wikimedia.org/wiki/File:Jorge_Luis_Borges_1951,_by_Grete_Stern.jpg"
                >
                  Grete Stern’s 1951 portrait of Borges
                </a>
                appears in <em>Truth by accident</em>.
                <span :if={!@essays?}>
                  The original cover uses <a
                    class="underline"
                    href="https://www.pexels.com/photo/modern-library-bookshelves-perspective-37700271/"
                  >jc Qi’s library photograph</a>.
                </span>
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
