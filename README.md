# Expense Split Application

A full-stack expense splitting application built with Flutter (frontend) and Node.js (backend).

## Features

- **User Management**: Registration, login, profile management, friends system
- **Group Management**: Create/edit groups, add members, role management
- **Expense Tracking**: Add expenses with multiple split methods
- **Split Methods**: Equal, Unequal, Percentage, Shares
- **Balance & Settlement**: Track who owes whom, simplified settlements
- **Transaction History**: Complete expense and payment history

## Tech Stack

### Backend
- Node.js with Express.js
- MongoDB with Mongoose
- JWT Authentication
- Multer for file uploads

### Frontend
- Flutter with Provider state management
- Clean architecture
- Material Design 3

## Getting Started

### Prerequisites
- Node.js (v18+)
- MongoDB
- Flutter SDK (3.10+)

### Backend Setup

1. Navigate to the backend directory:
```bash
cd backend
```

2. Install dependencies:
```bash
npm install
```

3. Create a `.env` file (copy from `.env.example`):
```bash
cp .env.example .env
```

4. Start MongoDB and run the server:
```bash
npm run dev
```

The API will be available at `http://localhost:5000`

### Frontend Setup

1. Navigate to the frontend directory:
```bash
cd frontend
```

2. Install dependencies:
```bash
flutter pub get
```

3. Update the API URL in `lib/config/api_config.dart` if needed

4. Run the app:
```bash
flutter run
```

## API Endpoints

### Authentication
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login user
- `GET /api/auth/me` - Get current user

### Users
- `GET /api/users/search` - Search users
- `PUT /api/users/profile` - Update profile
- `GET /api/users/friends` - Get friends list
- `POST /api/users/friends/request` - Send friend request

### Groups
- `GET /api/groups` - Get all groups
- `POST /api/groups` - Create group
- `GET /api/groups/:id` - Get group details
- `PUT /api/groups/:id` - Update group
- `POST /api/groups/:id/members` - Add member
- `DELETE /api/groups/:id/members/:memberId` - Remove member

### Expenses
- `GET /api/expenses/group/:groupId` - Get group expenses
- `POST /api/expenses` - Create expense
- `PUT /api/expenses/:id` - Update expense
- `DELETE /api/expenses/:id` - Delete expense

### Settlements
- `GET /api/settlements/user/balance` - Get user's overall balance
- `GET /api/settlements/group/:groupId/balances` - Get group balances
- `GET /api/settlements/group/:groupId/simplified` - Get simplified debts
- `POST /api/settlements` - Create settlement

## Project Structure

### Backend
```
backend/
├── config/         # Database configuration
├── controllers/    # Route handlers
├── middleware/     # Auth, validation, error handling
├── models/         # Mongoose schemas
├── routes/         # API routes
├── server.js       # Entry point
└── package.json
```

### Frontend
```
frontend/lib/
├── config/         # Theme, API config
├── models/         # Data models
├── providers/      # State management
├── screens/        # UI screens
├── services/       # API services
└── main.dart       # Entry point
```

## License

ISC
