import UIKit
import WebKit
import Capacitor

/// Uygulamanın kendi yerel eklentisini (Bahce) Capacitor'a tanıtır.
class MainViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(BahcePlugin())
        if ProcessInfo.processInfo.arguments.contains("-gdSelfTest") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in self?.runSelfTest() }
        }
    }

    /// Yalnızca otomatik testte (simülatör, "-gdSelfTest" argümanı) çalışır.
    private func runSelfTest() {
        guard let wv = bridge?.webView else { return }
        let js = """
        const out = {};
        out.native = !!(window.Capacitor && Capacitor.isNativePlatform());
        out.pluginAvailable = Capacitor.isPluginAvailable('Bahce');
        try { out.healthAvailable = await Capacitor.Plugins.Bahce.healthAvailable(); } catch (e) { out.healthErr = String((e && e.message) || e); }
        try { const r = await Capacitor.Plugins.Bahce.pull(); out.pull = r; } catch (e) { out.pullErr = String((e && e.message) || e); }
        const st = document.querySelector('[data-act="start"]'); if (st) { st.click(); out.onboarded = true; }
        await new Promise(r => setTimeout(r, 1500));
        const hb = document.querySelector('.hk [data-act="healthtog"]');
        out.healthButton = !!hb;
        if (hb) { hb.scrollIntoView(); hb.click(); out.clicked = true; }
        return JSON.stringify(out);
        """
        wv.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { result in
            var s = "{}"
            switch result {
            case .success(let v): s = (v as? String) ?? "\(String(describing: v))"
            case .failure(let e): s = "{\"jsError\": \"\(e.localizedDescription)\"}"
            }
            NSLog("GDSELFTEST %@", s)
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("selftest.json")
            try? s.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
