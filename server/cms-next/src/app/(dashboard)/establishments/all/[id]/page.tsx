"use client";

import { useParams } from "next/navigation";
import { EstablishmentDetailPage } from "@/components/establishments/EstablishmentDetailPage";

export default function AllEstablishmentDetailPage() {
  const { id } = useParams<{ id: string }>();
  return <EstablishmentDetailPage id={id} basePath="/establishments/all" partnerDefault={false} allowDelete={false} />;
}
