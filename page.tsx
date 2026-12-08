import Link from "next/link";
import { BadgeCheck, Star, MapPin, Share2, Heart } from "lucide-react";
import { Button } from "@/components/ui/button";

// TODO: fetch the artist by id/slug from Supabase (artists join profiles),
// plus their portfolio_items, reviews, and follower_count. `params.slug`
// is the artist's profiles.id for now — swap to a real slug column later.
export default function ArtistProfilePage({ params }: { params: { slug: string } }) {
  return (
    <main className="pb-20">
      {/* Cover */}
      <div className="h-56 w-full bg-forest-100 md:h-72" />

      <div className="container-mehndify -mt-16">
        <div className="flex flex-col items-start gap-6 md:flex-row md:items-end md:justify-between">
          <div className="flex items-end gap-5">
            <div className="h-32 w-32 rounded-2xl border-4 border-ivory bg-forest-300 shadow-card" />
            <div>
              <div className="flex items-center gap-1.5">
                <h1 className="text-2xl text-forest md:text-3xl">Artist Name</h1>
                <BadgeCheck className="h-5 w-5 text-henna" />
                <span className="rounded-full bg-champagne-500 px-2.5 py-0.5 text-xs font-medium text-forest-900">
                  Premium
                </span>
              </div>
              <p className="mt-1 flex items-center gap-1 text-sm text-ink/60">
                <MapPin className="h-3.5 w-3.5" /> Jaipur, Rajasthan
              </p>
            </div>
          </div>

          <div className="flex gap-3">
            <Button variant="secondary" size="sm"><Heart className="h-4 w-4" /> Follow</Button>
            <Button variant="ghost" size="sm"><Share2 className="h-4 w-4" /> Share</Button>
            <Link href={`/booking/${params.slug}`}>
              <Button size="sm">Book now</Button>
            </Link>
          </div>
        </div>

        {/* Stats row */}
        <div className="mt-8 flex gap-8 border-y border-forest-100 py-4 text-sm">
          <Stat label="Followers" value="2,400" />
          <Stat label="Reviews" value="312" />
          <Stat label="Rating" value="4.9" icon={<Star className="h-3.5 w-3.5 fill-champagne-500 text-champagne-500" />} />
          <Stat label="Experience" value="6 yrs" />
        </div>

        <p className="mt-6 max-w-2xl text-ink/70">
          Specializing in bridal and Arabic mehndi with a modern, minimal
          finish. Based in Jaipur, available for home, salon, and studio
          bookings — and happy to travel for destination weddings.
        </p>

        {/* Portfolio masonry */}
        <section className="mt-10">
          <h2 className="mb-4 text-xl text-forest">Portfolio</h2>
          <div className="columns-2 gap-4 sm:columns-3 md:columns-4">
            {Array.from({ length: 12 }).map((_, i) => (
              <div
                key={i}
                className="card-lift mb-4 break-inside-avoid rounded-xl bg-forest-100"
                style={{ height: 200 + (i % 3) * 60 }}
              />
            ))}
          </div>
        </section>

        {/* Reviews */}
        <section className="mt-14">
          <h2 className="mb-4 text-xl text-forest">Reviews</h2>
          <div className="space-y-4">
            {Array.from({ length: 3 }).map((_, i) => (
              <div key={i} className="rounded-2xl border border-forest-100 p-5">
                <div className="mb-1 flex items-center gap-1">
                  {Array.from({ length: 5 }).map((_, j) => (
                    <Star key={j} className="h-3.5 w-3.5 fill-champagne-500 text-champagne-500" />
                  ))}
                </div>
                <p className="text-sm text-ink/70">
                  Beautiful, delicate work — arrived on time and was so easy to communicate with.
                </p>
                <p className="mt-2 text-xs text-ink/40">Verified booking · 2 weeks ago</p>
              </div>
            ))}
          </div>
        </section>
      </div>
    </main>
  );
}

function Stat({ label, value, icon }: { label: string; value: string; icon?: React.ReactNode }) {
  return (
    <div>
      <div className="flex items-center gap-1 font-medium text-forest">
        {icon} {value}
      </div>
      <div className="text-xs text-ink/50">{label}</div>
    </div>
  );
}
