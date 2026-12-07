"use client";

import { useParams } from "next/navigation";
import { EstablishmentDetailPage } from "@/components/establishments/EstablishmentDetailPage";

export default function PartnerEstablishmentDetailPage() {
  const { id } = useParams<{ id: string }>();
  return <EstablishmentDetailPage id={id} basePath="/establishments/partner" partnerDefault allowDelete />;
}
