# P06 — E-Commerce Application Documentation

## 1. Project Overview
- **Project ID:** P06
- **Title:** E-Commerce Application
- **Platform:** Flutter & Dart (Android / Windows / Cross-platform)
- **Backend:** Firebase Authentication & Cloud Firestore

An online shopping application where customers browse, search, and filter products, manage a persistent shopping cart, place simulated orders, and track order statuses in real time. Administrators manage products, categories, customer accounts, and order fulfillment statuses from a dedicated Admin Dashboard.

---

## 2. Use-Case Diagram

```mermaid
flowchart LR
    Customer(["Customer"])
    Admin(["Admin"])

    subgraph Auth["Authentication"]
        UC1["Register Account"]
        UC2["Login / Logout"]
        UC3["Reset Password"]
    end

    subgraph Shopping["Customer Shopping"]
        UC4["Browse, Search & Filter Products"]
        UC5["View Product Details"]
        UC6["Manage Shopping Cart"]
        UC7["Checkout & Place Simulated Order"]
        UC8["Track & Cancel Pending Orders"]
        UC9["View & Update Profile"]
    end

    subgraph Administration["Admin Management"]
        UC10["View Store Statistics"]
        UC11["CRUD Products & Categories"]
        UC12["Seed Sample Catalog"]
        UC13["View & Update Order Status"]
        UC14["View & Manage Customers"]
    end

    Customer --> UC1
    Customer --> UC2
    Customer --> UC3
    Customer --> UC4
    Customer --> UC5
    Customer --> UC6
    Customer --> UC7
    Customer --> UC8
    Customer --> UC9

    Admin --> UC2
    Admin --> UC3
    Admin --> UC10
    Admin --> UC11
    Admin --> UC12
    Admin --> UC13
    Admin --> UC14
```

---

## 3. Navigation Diagram

```mermaid
flowchart TD
    Start(["App Launch"]) --> AuthWrapper["AuthWrapper"]

    AuthWrapper -->|"Not Signed In"| Login["LoginScreen"]
    Login <-->|"Create Account"| Register["RegisterScreen"]
    Login -->|"Forgot Password"| ResetPwd["Password Reset Email"]

    AuthWrapper -->|"role == customer"| CustomerHome["CustomerHomeScreen"]
    AuthWrapper -->|"role == admin"| AdminHome["AdminHomeScreen"]

    CustomerHome -->|"Tap Product"| ProductDetails["ProductDetailsScreen"]
    CustomerHome -->|"Cart Icon"| Cart["CartScreen"]
    CustomerHome -->|"Orders Icon"| OrderHistory["OrderHistoryScreen"]
    CustomerHome -->|"Profile Icon"| Profile["ProfileScreen"]

    ProductDetails -->|"View Cart"| Cart
    Cart -->|"Proceed to Checkout"| Checkout["CheckoutScreen"]
    Checkout -->|"Order Placed"| CustomerHome
    Profile -->|"My Orders"| OrderHistory

    AdminHome -->|"Manage Products & Categories"| AdminProducts["AdminProductsScreen"]
    AdminHome -->|"Manage Orders"| AdminOrders["AdminOrdersScreen"]
    AdminHome -->|"Manage Customers"| AdminCustomers["AdminCustomersScreen"]
```

---

## 4. Cloud Firestore Schema & ER Diagram

```mermaid
erDiagram
    USERS ||--o{ ORDERS : places
    CATEGORIES ||--o{ PRODUCTS : groups

    USERS {
        string uid PK
        string name
        string email
        string phone
        string address
        string role
        timestamp createdAt
    }

    PRODUCTS {
        string id PK
        string title
        string description
        string category
        number price
        number rating
        number stock
        string thumbnail
        array images
        timestamp createdAt
    }

    CATEGORIES {
        string id PK
        string name
        timestamp createdAt
    }

    ORDERS {
        string id PK
        string userId FK
        string customerName
        string phone
        string address
        string paymentMethod
        array items
        number totalAmount
        string status
        timestamp createdAt
    }
```

### `users/{uid}`
| Field | Type | Description |
| :--- | :--- | :--- |
| `uid` | `string` | Firebase Auth UID |
| `name` | `string` | Full name |
| `email` | `string` | Email address |
| `phone` | `string` | Phone number (optional) |
| `address` | `string` | Default delivery address (optional) |
| `role` | `string` | `'customer'` or `'admin'` |
| `createdAt` | `timestamp` | Account creation timestamp |

### `products/{productId}`
| Field | Type | Description |
| :--- | :--- | :--- |
| `title` | `string` | Product title |
| `description` | `string` | Product description |
| `category` | `string` | Category slug/name |
| `price` | `number` | Unit price |
| `rating` | `number` | Product rating |
| `stock` | `number` | Available inventory |
| `thumbnail` | `string` | Main image URL |
| `images` | `array<string>` | Gallery image URLs |
| `createdAt` | `timestamp` | Creation timestamp |

### `categories/{categoryId}`
| Field | Type | Description |
| :--- | :--- | :--- |
| `name` | `string` | Normalized category name |
| `createdAt` | `timestamp` | Creation timestamp |

### `orders/{orderId}`
| Field | Type | Description |
| :--- | :--- | :--- |
| `userId` | `string` | Customer UID |
| `customerName` | `string` | Recipient name |
| `phone` | `string` | Contact phone |
| `address` | `string` | Delivery address |
| `paymentMethod` | `string` | `'Cash on Delivery'` or `'Simulated Card Payment'` |
| `items` | `array<map>` | Ordered line items (`productId`, `title`, `price`, `quantity`, `total`, `thumbnail`) |
| `totalAmount` | `number` | Total order amount |
| `status` | `string` | `'Pending'`, `'Processing'`, `'Shipped'`, `'Delivered'`, or `'Cancelled'` |
| `createdAt` | `timestamp` | Order placement timestamp |

---

## 5. Firestore Security Rules
Security rules are defined in [firestore.rules](../firestore.rules) and configured in [firebase.json](../firebase.json):
- **Users:** Users can read/update only their own profile (without escalating `role`); admins can read/update/delete any user.
- **Products & Categories:** Publicly readable; only admins can create, update, or delete.
- **Orders:** Signed-in users can create orders for themselves with `Pending` status, read their own orders, and cancel their own `Pending` orders; admins can read and update any order.

Deploy rules with Firebase CLI:
```bash
firebase deploy --only firestore:rules
```
