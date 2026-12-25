using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Security.Cryptography;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new BootstrapForm());
    }
}

internal sealed class BootstrapForm : Form
{
    private const string Tag = "v0.1.0-build.9.1";
    private const string BaseUrl = "https://github.com/gshellmr-code/android17-qemu-windows/releases/download/" + Tag + "/";
    private const string InstallerName = "Android17-QEMU-Setup.exe";
    private readonly string[] Parts = {
        "Android17-QEMU-Setup.exe.part001",
        "Android17-QEMU-Setup.exe.part002"
    };
    private readonly Label status = new Label();
    private readonly ProgressBar progress = new ProgressBar();
    private readonly Button install = new Button();
    private readonly Label detail = new Label();

    public BootstrapForm()
    {
        Text = "Android 17 QEMU — Web Installer";
        ClientSize = new Size(560, 190);
        MinimumSize = new Size(576, 229);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        Font = new Font("Segoe UI", 9F);

        var heading = new Label {
            Text = "Android 17 QEMU",
            Font = new Font("Segoe UI", 16F, FontStyle.Bold),
            AutoSize = true,
            Location = new Point(24, 18)
        };
        status.AutoSize = false;
        status.Text = "Ready to download the installer";
        status.Location = new Point(26, 62);
        status.Size = new Size(505, 22);

        progress.Location = new Point(26, 92);
        progress.Size = new Size(505, 20);
        progress.Minimum = 0;
        progress.Maximum = 100;

        detail.Location = new Point(26, 119);
        detail.Size = new Size(505, 20);
        detail.Text = "Downloads two verified parts from the official GitHub Release.";

        install.Text = "Download and Install";
        install.Size = new Size(170, 34);
        install.Location = new Point(361, 145);
        install.Click += async (s, e) => await StartInstallAsync();

        Controls.Add(heading);
        Controls.Add(status);
        Controls.Add(progress);
        Controls.Add(detail);
        Controls.Add(install);
    }

    private async Task StartInstallAsync()
    {
        install.Enabled = false;
        string work = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "Android17QEMU", "WebInstaller");
        string output = Path.Combine(work, InstallerName);

        try
        {
            Directory.CreateDirectory(work);
            DriveInfo drive = new DriveInfo(Path.GetPathRoot(work));
            if (drive.AvailableFreeSpace < 3700L * 1024L * 1024L)
                throw new InvalidOperationException("At least 3.7 GB of free disk space is required on the system drive.");

            using (var http = new HttpClient())
            {
                http.Timeout = TimeSpan.FromHours(2);
                SetStatus("Reading release checksums...", 0, "Connecting to GitHub Releases");
                string manifest = await http.GetStringAsync(BaseUrl + "SHA256SUMS.txt");
                var hashes = ParseManifest(manifest);

                if (!hashes.ContainsKey(InstallerName))
                    throw new InvalidDataException("The release checksum manifest does not contain the installer hash.");

                if (File.Exists(output)) File.Delete(output);

                for (int i = 0; i < Parts.Length; i++)
                {
                    string partName = Parts[i];
                    if (!hashes.ContainsKey(partName))
                        throw new InvalidDataException("Missing checksum for " + partName);

                    string partPath = Path.Combine(work, partName);
                    SetStatus("Downloading part " + (i + 1) + " of " + Parts.Length + "...", i * 45,
                        "Large download; keep this window open.");

                    await DownloadFileAsync(http, BaseUrl + partName, partPath, i);

                    SetStatus("Verifying part " + (i + 1) + "...", 45 + i * 5,
                        "Checking SHA-256 before joining.");

                    string actualPartHash = ComputeSha256(partPath);
                    if (!String.Equals(actualPartHash, hashes[partName], StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException(partName + " failed SHA-256 verification. The download may be incomplete or corrupted.");

                    SetStatus("Joining verified part " + (i + 1) + "...", 50 + i * 20,
                        "Reconstructing " + InstallerName);

                    using (var input = new FileStream(partPath, FileMode.Open, FileAccess.Read, FileShare.Read))
                    using (var target = new FileStream(output, FileMode.Append, FileAccess.Write, FileShare.None))
                    {
                        await input.CopyToAsync(target, 1024 * 1024);
                    }
                    File.Delete(partPath);
                }

                SetStatus("Verifying complete installer...", 95, "Final SHA-256 integrity check");
                string finalHash = ComputeSha256(output);
                if (!String.Equals(finalHash, hashes[InstallerName], StringComparison.OrdinalIgnoreCase))
                    throw new InvalidDataException("The reconstructed installer failed its final SHA-256 check. It will not be launched.");

                SetStatus("Verified. Starting installer...", 100, "Windows may ask for administrator permission.");
                var start = new ProcessStartInfo {
                    FileName = output,
                    WorkingDirectory = work,
                    UseShellExecute = true,
                    Verb = "runas"
                };
                Process.Start(start);
                MessageBox.Show(this,
                    "The installer was downloaded, verified, and started.\r\n\r\n" + output,
                    "Android 17 QEMU", MessageBoxButtons.OK, MessageBoxIcon.Information);
                Close();
            }
        }
        catch (System.ComponentModel.Win32Exception ex)
        {
            if (ex.NativeErrorCode == 1223)
                SetStatus("Administrator approval was cancelled.", 100, "The verified installer remains in the download folder.");
            else
                ShowError(ex.Message);
        }
        catch (Exception ex)
        {
            ShowError(ex.Message);
        }
        finally
        {
            if (!IsDisposed) install.Enabled = true;
        }
    }

    private async Task DownloadFileAsync(HttpClient http, string url, string destination, int partIndex)
    {
        using (var response = await http.GetAsync(url, HttpCompletionOption.ResponseHeadersRead))
        {
            response.EnsureSuccessStatusCode();
            long total = response.Content.Headers.ContentLength ?? -1;
            using (var input = await response.Content.ReadAsStreamAsync())
            using (var output = new FileStream(destination, FileMode.Create, FileAccess.Write, FileShare.None, 1024 * 1024, true))
            {
                byte[] buffer = new byte[1024 * 1024];
                long received = 0;
                int read;
                while ((read = await input.ReadAsync(buffer, 0, buffer.Length)) > 0)
                {
                    await output.WriteAsync(buffer, 0, read);
                    received += read;
                    if (total > 0)
                    {
                        int partProgress = (int)(received * 40L / total);
                        int overall = partIndex == 0 ? partProgress : 45 + partProgress;
                        SetStatus("Downloading part " + (partIndex + 1) + " of " + Parts.Length + "...", overall,
                            FormatBytes(received) + (total > 0 ? " / " + FormatBytes(total) : ""));
                    }
                }
                await output.FlushAsync();
            }
        }
    }

    private static Dictionary<string, string> ParseManifest(string text)
    {
        var result = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        foreach (string line in text.Split(new[] { '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
        {
            string[] fields = line.Trim().Split((char[])null, StringSplitOptions.RemoveEmptyEntries);
            if (fields.Length >= 2 && fields[0].Length == 64)
                result[fields[1]] = fields[0];
        }
        return result;
    }

    private static string ComputeSha256(string path)
    {
        using (var sha = SHA256.Create())
        using (var stream = File.OpenRead(path))
            return BitConverter.ToString(sha.ComputeHash(stream)).Replace("-", "").ToLowerInvariant();
    }

    private void SetStatus(string message, int value, string sub)
    {
        if (InvokeRequired)
        {
            BeginInvoke(new Action<string, int, string>(SetStatus), message, value, sub);
            return;
        }
        status.Text = message;
        progress.Value = Math.Max(progress.Minimum, Math.Min(progress.Maximum, value));
        detail.Text = sub;
        Application.DoEvents();
    }

    private void ShowError(string message)
    {
        SetStatus("Installation preparation failed.", progress.Value, "No unverified installer was launched.");
        MessageBox.Show(this, message, "Android 17 QEMU — Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
    }

    private static string FormatBytes(long bytes)
    {
        return (bytes / 1024d / 1024d).ToString("0.0") + " MB";
    }
}