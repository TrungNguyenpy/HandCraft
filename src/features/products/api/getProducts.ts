import type { Product } from "@/types/product"
import { prisma } from "@/lib/prisma/client"
import type { Product as PrismaProduct } from "@prisma/client"

export async function getProducts(): Promise<Product[]> {
  const products: PrismaProduct[] = await prisma.product.findMany()
  return products.map((p) => ({
    id: p.id,
    name: p.name,
    description: p.description ?? "",
    price: p.price.toNumber(),
    stock: p.stock,
    image_url: p.imageUrl ?? "/products/placeholder-2.svg",
    category_id: p.categoryId ?? 0,
  }))
}

