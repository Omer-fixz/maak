import { useEffect, useMemo, useState } from "react";
import { GoogleMap, Marker, useJsApiLoader } from "@react-google-maps/api";

const defaultCenter = { lat: 15.5007, lng: 32.5599 }; // Khartoum area

type Props = {
  apiKey: string;
};

export function MaakMapView({ apiKey }: Props) {
  const { isLoaded, loadError } = useJsApiLoader({
    id: "maak-google-maps",
    googleMapsApiKey: apiKey,
    version: "weekly",
    libraries: ["geometry"],
  });

  const [pos, setPos] = useState<google.maps.LatLngLiteral | null>(null);

  useEffect(() => {
    if (!navigator.geolocation) return;
    const watch = navigator.geolocation.watchPosition(
      (p) => {
        setPos({
          lat: p.coords.latitude,
          lng: p.coords.longitude,
        });
      },
      () => {},
      {
        enableHighAccuracy: true,
        maximumAge: 0,
        timeout: 25000,
      },
    );
    return () => navigator.geolocation.clearWatch(watch);
  }, []);

  const center = useMemo(() => pos ?? defaultCenter, [pos]);

  if (!apiKey) {
    return <p>Missing VITE_GOOGLE_MAPS_API_KEY</p>;
  }
  if (loadError) {
    return <p>Map failed to load</p>;
  }
  if (!isLoaded) {
    return <p>Loading map…</p>;
  }

  return (
    <GoogleMap
      mapContainerStyle={{ width: "100%", height: "100%" }}
      center={center}
      zoom={13}
      options={{
        disableDefaultUI: false,
        gestureHandling: "greedy",
        mapTypeControl: false,
      }}
    >
      {pos && <Marker position={pos} />}
    </GoogleMap>
  );
}
