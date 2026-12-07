"use client";

import { useParams } from "next/navigation";
import { EstablishmentDetailPage } from "@/components/establishments/EstablishmentDetailPage";

export default function PremiumEstablishmentDetailPage() {
  const { id } = useParams<{ id: string }>();
  return <EstablishmentDetailPage id={id} basePath="/establishments/premium" partnerDefault={false} allowDelete={false} />;
}
