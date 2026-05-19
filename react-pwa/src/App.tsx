import "./styles.css";
import { MaakMapView } from "./components/MaakMapView";

const key = import.meta.env.VITE_GOOGLE_MAPS_API_KEY as string | undefined;

export default function App() {
  return (
    <div className="app">
      <header className="header">
        <h1>معك — Maak</h1>
        <p>وضع PWA مع خرائط دون اتصال جزئي</p>
      </header>
      <main className="map-shell">
        <MaakMapView apiKey={key ?? ""} />
      </main>
    </div>
  );
}
