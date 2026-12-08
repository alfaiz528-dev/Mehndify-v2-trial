export type DesignStyle =
  | "bridal" | "arabic" | "indo_arabic" | "minimal"
  | "traditional" | "modern" | "festival" | "custom";

export type ServiceMode = "home" | "salon" | "studio";
export type VerificationStatus = "unverified" | "pending" | "verified" | "rejected";
export type BookingStatus =
  | "pending" | "confirmed" | "in_progress" | "completed" | "cancelled" | "disputed";

export interface ArtistSummary {
  id: string;
  fullName: string;
  avatarUrl: string | null;
  city: string | null;
  state: string | null;
  priceMin: number | null;
  priceMax: number | null;
  ratingAvg: number;
  ratingCount: number;
  isVerified: boolean;
  isPremium: boolean;
  followerCount: number;
  coverImageUrl: string | null;
}

export interface PortfolioItem {
  id: string;
  artistId: string;
  mediaUrl: string;
  mediaType: "photo" | "video";
  style: DesignStyle;
  occasion: string | null;
  price: number | null;
  timeRequiredMinutes: number | null;
  difficulty: "simple" | "moderate" | "intricate" | null;
  likeCount: number;
}

export interface ExploreFilters {
  priceMin?: number;
  priceMax?: number;
  minRating?: number;
  city?: string;
  style?: DesignStyle;
  occasion?: string;
  language?: string;
  verifiedOnly?: boolean;
  premiumOnly?: boolean;
  availableDate?: string;
}
