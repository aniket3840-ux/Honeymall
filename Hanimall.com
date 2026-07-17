export interface UserAccount {
  email: string;
  role: 'user' | 'admin';
  balance: number;
  referredBy?: string;
  inviteRewarded?: boolean;
}

export interface Withdrawal {
  id: string;
  email: string;
  amount: number;
  method: 'upi' | 'bank';
  details: string;
  status: 'pending' | 'approved' | 'rejected';
  timestamp: string;
}

export interface Bet {
  id: string;
  playerEmail: string;
  gameInterval: '1m' | '3m';
  periodId: string;
  type: 'color' | 'number';
  selection: string;
  amount: number;
  status: 'pending' | 'won' | 'lost';
  payout: number;
  timestamp: string;
}

export interface GameHistoryEntry {
  periodId: string;
  winningNumber: number;
  winningColors: ('green' | 'red' | 'violet')[];
  timestamp: string;
}

export interface AdminStats {
  totalUsersCount: number;
  totalBetsCount: number;
  totalBetsAmount: number;
  totalPayoutAmount: number;
  overrideWinningNumber1m: number | null;
  overrideWinningNumber3m: number | null;
  users: UserAccount[];
  withdrawals?: Withdrawal[];
  recharges?: RechargeRequest[];
  pendingBets1m?: Bet[];
  pendingBets3m?: Bet[];
  settledBetsList?: Bet[];
}

export interface RechargeRequest {
  id: string;
  email: string;
  amount: number;
  utr: string;
  screenshot?: string; // base64 representation
  status: 'pending' | 'approved' | 'rejected';
  timestamp: string;
}

export interface AIPrediction {
  periodId: string;
  predictedColor: 'green' | 'red' | 'violet';
  predictedNumber: number;
  confidence: number;
  analysis: string;
}
