import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? "";
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? "";
const FIREBASE_KEY = Deno.env.get('FIREBASE_KEY') ?? "";

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

serve(async (req) => {
  try {
    const payload = await req.json();
    const { record, type, table, old_record } = payload;

    let targetUserId: string | null = null;
    let title = "";
    let body = "";
    let screen = "";

    switch (table) {
      case 'bookings':
        if (type === 'INSERT') {
          // Notify Driver: New booking request
          const { data: trip } = await supabase
            .from('trips')
            .select('driver_id, start_location_name, end_location_name')
            .eq('id', record.trip_id)
            .single();

          if (trip) {
            targetUserId = trip.driver_id;
            title = "طلب حجز جديد 🚗";
            body = `لديك طلب حجز جديد لرحلتك من ${trip.start_location_name} إلى ${trip.end_location_name}.`;
            screen = "my_trips";
          }
        } else if (type === 'UPDATE') {
          // Check for status change to 'confirmed' (Driver accepts)
          if (record.status === 'confirmed' && old_record?.status !== 'confirmed') {
            targetUserId = record.passenger_id;
            title = "تم قبول طلبك ✅";
            body = "وافق السائق على طلب انضمامك للرحلة. نتمنى لك رحلة سعيدة!";
            screen = "my_trips";
          }
          // Check for Quick Reply (last_status_msg change)
          else if (record.last_status_msg && record.last_status_msg !== old_record?.last_status_msg) {
             // Determine recipient based on who usually sends these
             // For simplicity, we notify the passenger if the driver updates it,
             // but here we just check if it's a booking update.
             // Usually, messages are sent by both. If it's a passenger note, driver gets it.
             // Logic: If status didn't change but message did, it's a chat update.

             // To be precise, we'd need to know the 'sender_id'.
             // Assuming driver updates this mostly for quick status.
             targetUserId = record.passenger_id;
             title = "رسالة من السائق 💬";
             body = record.last_status_msg;
             screen = "chat";
          }
        }
        break;

      case 'trips':
        if (type === 'UPDATE') {
          // Notify all confirmed passengers when trip status changes to 'active' or 'completed'
          if ((record.status === 'active' || record.status === 'completed') && record.status !== old_record?.status) {
            const { data: bookings } = await supabase
              .from('bookings')
              .select('passenger_id')
              .eq('trip_id', record.id)
              .eq('status', 'confirmed');

            if (bookings && bookings.length > 0) {
              const statusText = record.status === 'active' ? "بدأت الرحلة 🏁" : "وصلت الرحلة ✨";
              const bodyText = record.status === 'active'
                ? `بدأت رحلتك الآن من ${record.start_location_name}.`
                : `وصلت الرحلة إلى ${record.end_location_name}. شكراً لاستخدامك معاك!`;

              for (const booking of bookings) {
                const { data: profile } = await supabase
                  .from('profiles')
                  .select('fcm_token')
                  .eq('id', booking.passenger_id)
                  .single();

                if (profile?.fcm_token) {
                  await sendFCM(profile.fcm_token, statusText, bodyText, "my_trips");
                }
              }
              return new Response(JSON.stringify({ message: "Multi-notifications sent" }), { status: 200 });
            }
          }
        }
        break;

      case 'penalties':
        if (type === 'INSERT') {
          targetUserId = record.user_id;
          title = "تنبيه بخصم ⚠️";
          body = `تم خصم مبلغ ${record.amount} من رصيدك بسبب: ${record.reason || 'مخالفة السياسات'}.`;
          screen = "wallet";
        }
        break;

      case 'wallet_transactions': // Assuming a table for top-ups
        if (type === 'UPDATE' && record.status === 'approved' && old_record?.status === 'pending') {
          targetUserId = record.user_id;
          title = "تم شحن الرصيد ✅";
          body = `تمت الموافقة على طلب الشحن بمبلغ ${record.amount} SDG.`;
          screen = "wallet";
        }
        break;
    }

    if (targetUserId && title && body) {
      const { data: profile } = await supabase
        .from('profiles')
        .select('fcm_token')
        .eq('id', targetUserId)
        .single();

      if (profile?.fcm_token) {
        await sendFCM(profile.fcm_token, title, body, screen);
      }
    }

    return new Response(JSON.stringify({ message: "Success" }), { status: 200 });
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), { status: 400 });
  }
});

async function sendFCM(to: string, title: string, body: string, screen: string) {
  return fetch('https://fcm.googleapis.com/fcm/send', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `key=${FIREBASE_KEY}`,
    },
    body: JSON.stringify({
      to: to,
      notification: { title, body, sound: "default" },
      priority: 'high',
      data: {
        click_action: "FLUTTER_NOTIFICATION_CLICK",
        screen: screen,
      }
    }),
  });
}
