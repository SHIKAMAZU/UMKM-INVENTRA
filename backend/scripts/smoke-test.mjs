const BASE = process.env.API_URL ?? 'http://localhost:3000';

let passed = 0;
let failed = 0;

function check(name, condition, detail = '') {
  if (condition) {
    passed += 1;
    console.log(`PASS  ${name}`);
  } else {
    failed += 1;
    console.log(`FAIL  ${name} ${detail}`);
  }
}

async function request(path, { method = 'GET', token, body, form } = {}) {
  const headers = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body) headers['Content-Type'] = 'application/json';

  const res = await fetch(`${BASE}${path}`, {
    method,
    headers,
    body: form ?? (body ? JSON.stringify(body) : undefined),
  });

  let json = null;
  try {
    json = await res.json();
  } catch {
    json = null;
  }
  return { status: res.status, json };
}

async function login(email, password) {
  const res = await request('/api/auth/login', { method: 'POST', body: { email, password } });
  return res.json?.data?.token;
}

async function main() {
  const suffix = Date.now();

  const health = await request('/api/health');
  check('GET /api/health -> 200', health.status === 200, JSON.stringify(health.json));

  const unauth = await request('/api/products');
  check('GET /api/products tanpa token -> 401', unauth.status === 401, JSON.stringify(unauth.json));

  const badRegister = await request('/api/auth/register', {
    method: 'POST',
    body: { name: 'X', email: 'bukan-email', password: '123' },
  });
  check('register invalid -> 422', badRegister.status === 422, JSON.stringify(badRegister.json));

  const adminToken = await login('admin@toko.test', 'admin123');
  const staffToken = await login('user@toko.test', 'user123');
  check('login admin', Boolean(adminToken));
  check('login staff', Boolean(staffToken));

  const wrongPassword = await request('/api/auth/login', {
    method: 'POST',
    body: { email: 'admin@toko.test', password: 'salah' },
  });
  check('login password salah -> 401', wrongPassword.status === 401);

  const me = await request('/api/auth/me', { token: adminToken });
  check('GET /api/auth/me -> admin', me.json?.data?.role === 'admin');

  const products = await request('/api/products?limit=100', { token: staffToken });
  check(
    'staff GET products -> 200 + data',
    products.status === 200 && Array.isArray(products.json?.data) && products.json.data.length > 0
  );

  const category = await request('/api/categories', {
    method: 'POST',
    token: adminToken,
    body: { name: `Kategori Uji ${suffix}`, description: 'dibuat oleh smoke test' },
  });
  check('admin POST category -> 201', category.status === 201, JSON.stringify(category.json));
  const categoryId = category.json?.data?.id;

  const staffCreateCategory = await request('/api/categories', {
    method: 'POST',
    token: staffToken,
    body: { name: `Staff Dilarang ${suffix}` },
  });
  check('staff POST category -> 403', staffCreateCategory.status === 403);

  const product = await request('/api/products', {
    method: 'POST',
    token: adminToken,
    body: {
      category_id: categoryId,
      sku: `UJI-${suffix}`,
      name: 'Produk Uji',
      description: 'produk untuk smoke test',
      price: 15000,
      stock: 10,
      min_stock: 3,
    },
  });
  check('admin POST product -> 201', product.status === 201, JSON.stringify(product.json));
  const productId = product.json?.data?.id;

  const staffCreateProduct = await request('/api/products', {
    method: 'POST',
    token: staffToken,
    body: { category_id: categoryId, sku: `STF-${suffix}`, name: 'Staff Dilarang', price: 1000 },
  });
  check('staff POST product -> 403', staffCreateProduct.status === 403);

  const stockIn = await request(`/api/products/${productId}/stock`, {
    method: 'POST',
    token: staffToken,
    body: { type: 'in', quantity: 5, note: 'uji stok masuk' },
  });
  check(
    'staff POST stock in -> 201 stok 15',
    stockIn.status === 201 && stockIn.json?.data?.product?.stock === 15,
    JSON.stringify(stockIn.json)
  );

  const stockOut = await request(`/api/products/${productId}/stock`, {
    method: 'POST',
    token: staffToken,
    body: { type: 'out', quantity: 100 },
  });
  check('stock out melebihi stok -> 400', stockOut.status === 400, JSON.stringify(stockOut.json));

  const png = Buffer.from(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    'base64'
  );
  const form = new FormData();
  form.append('image', new Blob([png], { type: 'image/png' }), 'test.png');
  const upload = await request(`/api/products/${productId}/image`, {
    method: 'POST',
    token: adminToken,
    form,
  });
  check(
    'admin upload gambar -> 200 + image_url',
    upload.status === 200 && Boolean(upload.json?.data?.image_url),
    JSON.stringify(upload.json)
  );

  const imageUrl = upload.json?.data?.image_url;
  if (imageUrl) {
    const fullImageUrl = /^https?:\/\//i.test(imageUrl) ? imageUrl : `${BASE}${imageUrl}`;
    const imageRes = await fetch(fullImageUrl);
    check('GET gambar terunggah -> 200', imageRes.status === 200);
  }

  const wrongType = new FormData();
  wrongType.append('image', new Blob(['bukan gambar'], { type: 'text/plain' }), 'test.txt');
  const badUpload = await request(`/api/products/${productId}/image`, {
    method: 'POST',
    token: adminToken,
    form: wrongType,
  });
  check('upload tipe salah -> 422', badUpload.status === 422, JSON.stringify(badUpload.json));

  const movements = await request('/api/stock-movements?limit=100', { token: adminToken });
  check('admin GET stock-movements -> 200', movements.status === 200);

  const staffMovements = await request('/api/stock-movements', { token: staffToken });
  check('staff GET stock-movements -> 403', staffMovements.status === 403);

  const users = await request('/api/users', { token: adminToken });
  check('admin GET users -> 200', users.status === 200);

  const duplicateSku = await request('/api/products', {
    method: 'POST',
    token: adminToken,
    body: { category_id: categoryId, sku: `UJI-${suffix}`, name: 'Duplikat', price: 1000 },
  });
  check('SKU duplikat -> 409', duplicateSku.status === 409, JSON.stringify(duplicateSku.json));

  const notFound = await request('/api/products/99999999', { token: adminToken });
  check('produk tidak ada -> 404', notFound.status === 404);

  const customerEmail = `customer-${suffix}@toko.test`;
  const regCustomer = await request('/api/auth/register', {
    method: 'POST',
    body: { name: 'Customer Uji', email: customerEmail, password: 'customer123' },
  });
  check('register customer -> 201', regCustomer.status === 201, JSON.stringify(regCustomer.json));
  const customerToken = await login(customerEmail, 'customer123');
  check('login customer', Boolean(customerToken));

  const paymentInfo = await request('/api/orders/payment-info', { token: customerToken });
  check(
    'GET payment-info -> 200 rekening & e-wallet',
    paymentInfo.status === 200 &&
      Boolean(paymentInfo.json?.data?.bank?.account_number) &&
      Boolean(paymentInfo.json?.data?.ewallet?.number),
    JSON.stringify(paymentInfo.json)
  );

  const orderProduct = products.json?.data?.find((item) => item.stock > 0);
  check('produk seed tersedia untuk order', Boolean(orderProduct));

  const orderBody = (productId) => ({
    items: [{ product_id: productId, quantity: 1 }],
    payment_method: 'transfer',
    shipping_address: 'Jl. Uji No. 1, Bandung',
    phone: '081234567890',
    shipping_cost: 10000,
  });

  const staffOrder = await request('/api/orders', {
    method: 'POST',
    token: staffToken,
    body: orderBody(orderProduct?.id ?? 1),
  });
  check('staff POST order -> 403', staffOrder.status === 403, JSON.stringify(staffOrder.json));

  if (orderProduct) {
    const order = await request('/api/orders', {
      method: 'POST',
      token: customerToken,
      body: orderBody(orderProduct.id),
    });
    check(
      'customer POST order -> 201 pending',
      order.status === 201 && order.json?.data?.status === 'pending',
      JSON.stringify(order.json)
    );

    const orderId = order.json?.data?.id;
    check(
      'total order = subtotal + ongkir',
      order.json?.data?.total === Number(orderProduct.price) + 10000,
      JSON.stringify(order.json?.data)
    );

    const proofForm = new FormData();
    proofForm.append('image', new Blob([png], { type: 'image/png' }), 'bukti.png');
    const proof = await request(`/api/orders/${orderId}/payment`, {
      method: 'POST',
      token: customerToken,
      form: proofForm,
    });
    check(
      'customer upload bukti bayar -> 200 menunggu_verifikasi',
      proof.status === 200 && proof.json?.data?.payment_status === 'menunggu_verifikasi',
      JSON.stringify(proof.json)
    );

    const customerVerify = await request(`/api/orders/${orderId}/payment/verify`, {
      method: 'PUT',
      token: customerToken,
      body: {},
    });
    check('customer verifikasi pembayaran -> 403', customerVerify.status === 403);

    const verify = await request(`/api/orders/${orderId}/payment/verify`, {
      method: 'PUT',
      token: adminToken,
      body: {},
    });
    check(
      'admin verifikasi pembayaran -> 200 lunas',
      verify.status === 200 && verify.json?.data?.payment_status === 'lunas',
      JSON.stringify(verify.json)
    );

    const orderDetail = await request(`/api/orders/${orderId}`, { token: customerToken });
    check('customer GET detail pesanan -> 200', orderDetail.status === 200);

    const stockBefore = (await request(`/api/products/${orderProduct.id}`, { token: adminToken }))
      .json?.data?.stock;

    const orderToCancel = await request('/api/orders', {
      method: 'POST',
      token: customerToken,
      body: orderBody(orderProduct.id),
    });
    check('customer POST order kedua -> 201', orderToCancel.status === 201);
    const cancelId = orderToCancel.json?.data?.id;

    const stockAfterOrder = (await request(`/api/products/${orderProduct.id}`, { token: adminToken }))
      .json?.data?.stock;
    check('stok berkurang saat order dibuat', stockAfterOrder === stockBefore - 1);

    const cancel = await request(`/api/orders/${cancelId}/cancel`, {
      method: 'PUT',
      token: customerToken,
      body: {},
    });
    check(
      'customer batal pesanan -> 200 dibatalkan',
      cancel.status === 200 && cancel.json?.data?.status === 'dibatalkan',
      JSON.stringify(cancel.json)
    );

    const stockAfterCancel = (await request(`/api/products/${orderProduct.id}`, { token: adminToken }))
      .json?.data?.stock;
    check('stok kembali setelah batal', stockAfterCancel === stockBefore);

    const cancelAgain = await request(`/api/orders/${cancelId}/cancel`, {
      method: 'PUT',
      token: customerToken,
      body: {},
    });
    check('batal dua kali -> 400', cancelAgain.status === 400);

    const codOrder = await request('/api/orders', {
      method: 'POST',
      token: customerToken,
      body: { ...orderBody(orderProduct.id), payment_method: 'cod' },
    });
    check('customer POST order COD -> 201', codOrder.status === 201, JSON.stringify(codOrder.json));
    const codId = codOrder.json?.data?.id;

    const codVerify = await request(`/api/orders/${codId}/payment/verify`, {
      method: 'PUT',
      token: adminToken,
      body: {},
    });
    check(
      'admin tandai lunas COD tanpa bukti -> 200',
      codVerify.status === 200 && codVerify.json?.data?.payment_status === 'lunas',
      JSON.stringify(codVerify.json)
    );

    const codOrder2 = await request('/api/orders', {
      method: 'POST',
      token: customerToken,
      body: { ...orderBody(orderProduct.id), payment_method: 'cod' },
    });
    const codId2 = codOrder2.json?.data?.id;

    const codFinish = await request(`/api/orders/${codId2}/status`, {
      method: 'PUT',
      token: adminToken,
      body: { status: 'selesai' },
    });
    check(
      'COD otomatis lunas saat selesai',
      codFinish.status === 200 && codFinish.json?.data?.payment_status === 'lunas',
      JSON.stringify(codFinish.json)
    );
  }

  const del = await request(`/api/products/${productId}`, { method: 'DELETE', token: adminToken });
  check('admin DELETE product -> 200', del.status === 200);

  const delCategory = await request(`/api/categories/${categoryId}`, {
    method: 'DELETE',
    token: adminToken,
  });
  check('admin DELETE category -> 200', delCategory.status === 200);

  console.log(`\nHasil: ${passed} lulus, ${failed} gagal`);
  process.exit(failed === 0 ? 0 : 1);
}

main().catch((err) => {
  console.error('Smoke test error:', err);
  process.exit(1);
});
