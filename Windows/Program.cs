using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

internal static class Program
{
    const string Game = "https://harvest.example/";
    static readonly HttpClient Client = new(new HttpClientHandler { AllowAutoRedirect = false, UseProxy = false })
    {
        BaseAddress = new Uri("http://127.0.0.1:11434/"),
        Timeout = TimeSpan.FromSeconds(90), MaxResponseContentBufferSize = 1048576
    };

    [STAThread]
    static void Main()
    {
        ApplicationConfiguration.Initialize();
        using var window = new Form { Text = "Grand Harvest   •   Pinball Cider Mill", BackColor = Color.Black,
            ClientSize = new Size(1360, 865), WindowState = FormWindowState.Maximized };
        var view = new WebView2 { Dock = DockStyle.Fill, DefaultBackgroundColor = Color.Black };
        window.Controls.Add(view);
        window.Shown += async (_, _) =>
        {
            try
            {
                var folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PCM", "GrandHarvest");
                await view.EnsureCoreWebView2Async(await CoreWebView2Environment.CreateAsync(null, folder));
                var web = view.CoreWebView2;
                web.NavigationStarting += (_, e) => e.Cancel = e.Uri != Game;
                web.NewWindowRequested += (_, e) => e.Handled = true;
                web.AddWebResourceRequestedFilter(Game, CoreWebView2WebResourceContext.Document);
                web.WebResourceRequested += (_, e) =>
                {
                    if (e.Request.Uri == Game)
                        e.Response = web.Environment.CreateWebResourceResponse(
                            typeof(Program).Assembly.GetManifestResourceStream("game"), 200, "OK",
                            "Content-Type: text/html; charset=utf-8\r\nCache-Control: no-store");
                };
                bool busy = false;
                web.WebMessageReceived += async (_, e) =>
                {
                    if (e.Source != Game || busy) return;
                    busy = true;
                    string reply;
                    try
                    {
                        string prompt = e.TryGetWebMessageAsString();
                        if (prompt.Length > 8000) throw new InvalidDataException();
                        using var models = await Client.GetFromJsonAsync<JsonDocument>("api/tags");
                        string model = models.RootElement.GetProperty("models")[0].GetProperty("name").GetString();
                        if (model.Contains("cloud", StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException();
                        using var res = await Client.PostAsJsonAsync("api/generate",
                            new { model, prompt, stream = false, format = "json", options = new { temperature = 0.1, num_predict = 512 } });
                        res.EnsureSuccessStatusCode();
                        using var json = await res.Content.ReadFromJsonAsync<JsonDocument>();
                        reply = json.RootElement.GetProperty("response").GetString();
                    }
                    catch { reply = ""; }
                    finally { busy = false; }
                    if (!view.IsDisposed) web.PostWebMessageAsString(reply);
                };
                web.Navigate(Game);
            }
            catch (Exception ex) { MessageBox.Show("Use the standalone HTML edition if WebView2 is unavailable.\n" + ex.Message); window.Close(); }
        };
        Application.Run(window);
    }
}
