import { PrismaClient } from '@prisma/client'

const prisma = new PrismaClient()

async function main() {
  console.log('🌱 Bắt đầu dọn dẹp dữ liệu cũ...')
  
  // 1. Xóa dữ liệu cũ theo thứ tự phụ thuộc khóa ngoại (FK)
  await prisma.orderItem.deleteMany().catch(() => {})
  await prisma.order.deleteMany().catch(() => {})
  await prisma.review.deleteMany().catch(() => {})
  await prisma.productImage.deleteMany().catch(() => {})
  await prisma.cartItem.deleteMany().catch(() => {})
  await prisma.cart.deleteMany().catch(() => {})
  await prisma.address.deleteMany().catch(() => {})
  await prisma.product.deleteMany().catch(() => {})
  await prisma.category.deleteMany().catch(() => {})
  await prisma.user.deleteMany().catch(() => {})

  console.log('✅ Đã dọn dẹp xong. Bắt đầu nạp dữ liệu mẫu...')

  // 2. Tạo Người dùng mẫu (Users)
  const admin = await prisma.user.create({
    data: {
      name: 'Admin Handcraft',
      email: 'admin@handcraft.com',
      password: 'password123',
      role: 'admin',
    },
  })

  const customer1 = await prisma.user.create({
    data: {
      name: 'Nguyễn Văn An',
      email: 'nguyenvanan@gmail.com',
      password: 'password123',
      role: 'customer',
      addresses: {
        create: {
          fullName: 'Nguyễn Văn An',
          phone: '0987654321',
          line1: '123 Đường Lê Lợi',
          ward: 'Bến Nghé',
          district: 'Quận 1',
          province: 'TP. Hồ Chí Minh',
          isDefault: true,
        },
      },
    },
  })

  const customer2 = await prisma.user.create({
    data: {
      name: 'Trần Thị Lan Anh',
      email: 'lananh.tran@gmail.com',
      password: 'password123',
      role: 'customer',
    },
  })

  // 3. Tạo Danh mục (Categories)
  const catDecor = await prisma.category.create({
    data: {
      name: 'Handmade Decor',
      description: 'Trang trí không gian sống bằng sản phẩm thủ công mỹ nghệ tinh tế',
    },
  })

  const catJewelry = await prisma.category.create({
    data: {
      name: 'Trang sức & Phụ kiện',
      description: 'Trang sức thủ công, nhẫn, dây chuyền, vòng tay bằng bạc và gốm',
    },
  })

  const catCrochet = await prisma.category.create({
    data: {
      name: 'Sản phẩm móc len',
      description: 'Đồ chơi len, túi xách len và trang phục handmade',
    },
  })

  // 4. Tạo Sản phẩm (Products), Ảnh phụ (Images) & Đánh giá (Reviews)
  const p1 = await prisma.product.create({
    data: {
      name: 'Bình gốm thủ công họa tiết cổ truyền',
      slug: 'binh-gom-thu-cong-hoa-tiet-co-truyen',
      description: 'Bình gốm được vuốt tay thủ công từ mỏ đất sét Bát Tràng, nung ở nhiệt độ 1200 độ C mang lại độ bền cao và lớp men hỏa biến độc bản.',
      price: 350000,
      comparePrice: 420000,
      stock: 10,
      imageUrl: '/sp1.jpg',
      categoryId: catDecor.id,
      rating: 4.5,
      reviewCount: 2,
      images: {
        create: [
          { imageUrl: '/sp1.jpg' },
          { imageUrl: '/sp1-detail-1.jpg' },
        ],
      },
      reviews: {
        create: [
          {
            userId: customer1.id,
            rating: 5,
            comment: 'Sản phẩm rất đẹp, men gốm đều và cầm chắc tay. Đóng gói cẩn thận!',
          },
          {
            userId: customer2.id,
            rating: 4,
            comment: 'Giao hàng đúng hẹn, chất lượng gốm rất ổn.',
          },
        ],
      },
    },
  })

  const p2 = await prisma.product.create({
    data: {
      name: 'Giỏ mây đan họa tiết hình học',
      slug: 'gio-may-dan-hoa-tiet-hinh-hoc',
      description: 'Giỏ mây đan tự nhiên 100%, thích hợp làm giỏ đựng đồ, chậu cây decor hoặc giỏ đi picnic.',
      price: 220000,
      comparePrice: 280000,
      stock: 15,
      imageUrl: '/sp2.jpg',
      categoryId: catDecor.id,
      rating: 5.0,
      reviewCount: 1,
      images: {
        create: [{ imageUrl: '/sp2.jpg' }],
      },
      reviews: {
        create: [
          {
            userId: customer1.id,
            rating: 5,
            comment: 'Mây đan khít và rất chắc chắn. Đáng tiền!',
          },
        ],
      },
    },
  })

  const p3 = await prisma.product.create({
    data: {
      name: 'Đèn tre nghệ thuật trang trí phòng khách',
      slug: 'den-tre-nghe-thuat-trang-tri-phong-khach',
      description: 'Đèn thả trần bằng tre cạp kỹ chống mối mọt, tạo hiệu ứng ánh sáng ấm cúng cho không gian.',
      price: 480000,
      stock: 8,
      imageUrl: '/sp3.jpg',
      categoryId: catDecor.id,
      rating: 0,
      reviewCount: 0,
    },
  })

  const p4 = await prisma.product.create({
    data: {
      name: 'Tượng gỗ điêu khắc chú mèo may mắn',
      slug: 'tuong-go-dieu-khac-chu-meo-may-man',
      description: 'Điêu khắc từ gỗ xà cừ nguyên khối, chạm khắc thủ công tỉ mỉ từng đường nét.',
      price: 720000,
      comparePrice: 850000,
      stock: 5,
      imageUrl: '/sp4.jpg',
      categoryId: catDecor.id,
      rating: 0,
      reviewCount: 0,
    },
  })

  const p5 = await prisma.product.create({
    data: {
      name: 'Vòng tay bạc handmade khắc tên',
      slug: 'vong-tay-bac-handmade-khac-ten',
      description: 'Vòng tay làm từ bạc S925 nguyên chất, có thể khắc chữ hoặc ngày kỷ niệm theo yêu cầu.',
      price: 310000,
      stock: 25,
      imageUrl: '/sp5.jpg',
      categoryId: catJewelry.id,
      rating: 0,
      reviewCount: 0,
    },
  })

  const p6 = await prisma.product.create({
    data: {
      name: 'Túi tỏi len móc thủ công cho bé',
      slug: 'tui-toi-len-moc-thu-cong-cho-be',
      description: 'Móc tay từ sợi len milk cotton mềm mại, an toàn cho da bé. Dùng đựng tỏi hoặc phụ kiện.',
      price: 85000,
      stock: 30,
      imageUrl: '/sp6.jpg',
      categoryId: catCrochet.id,
      rating: 0,
      reviewCount: 0,
    },
  })

  // 5. Tạo Đơn hàng mẫu (Orders & OrderItems)
  await prisma.order.create({
    data: {
      userId: customer1.id,
      totalPrice: 570000,
      status: 'completed',
      items: {
        create: [
          {
            productId: p1.id,
            quantity: 1,
            price: 350000,
          },
          {
            productId: p2.id,
            quantity: 1,
            price: 220000,
          },
        ],
      },
    },
  })

  console.log('🎉 Seed dữ liệu thành công!')
}

main()
  .catch((e) => {
    console.error('❌ Lỗi khi thực hiện seed:', e)
    process.exit(1)
  })
  .finally(async () => {
    await prisma.$disconnect()
  })