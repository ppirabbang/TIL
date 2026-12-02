// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// 이벤트는 블록체인에 로그를 기록하는 방법
// 스마트 컨트랙트의 상태 변경을 외부에 알릴 때 사용
// 이벤트 선언
event _Transfer(address indexed from, address indexed to, uint256 value);

// 이벤트 발생
// emit Transfer(msg.sender, recipient, amount);

// 이벤트 용도
// 1. 프론트엔드 알림
// 2. 히스토리 기록 : 모든 Transfer 내역 조회 가능, 블록 탐색기에서 확인 가능
// 3. 가스 절약 : storage에 저장하는 것보다 저렴, 컨트랙트에서 직접 읽을 수는 없음

contract Example {
  // 기본 이벤트
  event Deposit(address user, uint256 amount);

  // indexed  파라미터 (검색가능, 최대 3개)
  event __Transfer(
    address indexed from,
    address indexed to,
    uint256 value
  );

  event _Swap(
    address indexed sender,
    uint256 amount0In,
    uint256 amount1In,
    uint256 amount0Out,
    uint256 amount1Out,
    address indexed to
  );
}

//indexed 파라미터
//indexed : 필터링/검색이 가능
event aTransfer(address indexed from, address indexed to, uint256 value);

//indexed 없이 : 데이터만 저장, 검색 불가
event Log(string message);

//이벤트 발생(emit)
contract Token {
  mapping(address => uint256) public balances;

  event ___Transfer(address indexed from, address indexed to, uint256 value);
  event Approval(address indexed owner, address indexed spender, uint256 value);

  function transfer(address to, uint256 amount) public returns (bool) {
    require(balances[msg.sender] >= amount, "Insufficient balance");

    balances[msg.sender] -= amount;
    balances[to] += amount;

    // 이벤트 발생 - 외부에서 감지 가능
    emit Transfer(msg.sender, to, amount);

    return true;
  }

  function approve(address spender, uint256 amount) public returns (bool) {
    // approve logic

    emit Approval(msg.sender, spender, amount);

    return true;
  }
}

//1. uniswap 스타일이벤트
contract Pair {
  event Mint(address indexed sender, uint256 amount0, uint256 amount1);
  event Burn(address indexed sender, uint256 amount0, uint256 amount1, address indexed to);
  event __Swap(
    address indexed sender,
    uint256 amount0In,
    uint256 amount1In,
    uint256 amount0Out,
    uint256 amount1Out,
    address indexed to
  );
  event Sync(uint112 reserve0, uint112 reserve1);

  function swap(uint256 amount0Out, uint256 amount1Out, address to) external {
    // swap logic

    // emit __Swap(msg.sender, amount0In, amount1In, amount0Out, amount1Out, to);
    // emit Sync(reserve0, reserve1);
  }
}

//ERC20 에서 필수로 정의해야 하는 이벤트
interface IERC20 {
  event ____Transfer(address indexed from, address indexed to, uint256 value);
  event Approval(address indexed owner, address indexed spender,uint256 value);
}

//Lending 프로토콜 이벤트
contract LendingPool {
  event Deposit(
    address indexed reserve,
    address indexed user,
    address indexed onBehalfOf,
    uint256 amount,
    uint16 referralCode
  );

  event Withdraw(
    address indexed reserve,
    address indexed user,
    address indexed to,
    uint256 amount
  );

  event Borrow(
    address indexed reserve,
    address indexed user,
    address indexed onBehalfOf,
    uint256 amount,
    uint256 borrowRateMode,
    uint256 borrowRate,
    uint16 referralCode
  );

  event Repay(
    address indexed reserve,
    address indexed user,
    address indexed repayer,
    uint256 amount
  );

  event LiquidactionCall(
    address indexed collateralAsset,
    address indexed debtAsset,
    address indexed user,
    uint256 debtToCover,
    uint256 liqidatedCollateralAmount,
    address liquidator,
    bool reveiveToken
  );
}

// 결론:
//   - 컨트랙트 내부에서 읽어야 함 → Storage
//   - 외부 알림/기록 목적 → Event (가스 절약)

// 가스 절약 예시
// 비효율적 : 히스토리를 storage에 저장
contract Expensive {
  struct TransferRecord {
    address from;
    address to;
    uint256 amount;
    uint256 timestamp;
  }

  TransferRecord[] public transferHistory; // 매우 비쌈
  function transfer(address to, uint256 amount) public {
    // ...
    transferHistory.push(TransferRecord(msg.sender, to, amount, block.timestamp));
  }
}

// 효율적 : 이벤트로 기록
contract Efficient {
  event ______Transfer(
    address indexed from,
    address indexed to,
    uint256 amount,
    uint256 timestamp
  );

  function transfer(address to, uint256 amount) public {
    // ...
    emit ______Transfer(msg.sender, to, amount, block.timestamp);
  }
}

// Anonymous 이벤트
contract _Example {
  // 일반 이벤트 : topic[0]에 이벤트 시그니처 해시 저장
  event Normal(uint256 value);

  // anonymous 이벤트 : 시그니처 없음, indexed 4개 가능
  // 거의 사용 안됨
  event Anonymous(uint256 indexed a, uint256 indexed b, uint256 indexed c, uint256 indexed d) anonymous;
}

// 이벤트 설계 팁
// 명확한 이름
event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
// 중요한 파라미터에 indexed
event Transfer(address indexed from, address indexed to, uint256 value);
// 충분한 정보 포함
event Swap(
  address indexed sender,
  uint256 amount0In,
  uint256 amount1In,
  uint256 amount0Out,
  uint256 amount1Out,
  address indexed to
);

// 실전 예제 : 멀티시그 지갑
contract MultiSigWallet {
  event Deposit(address indexed sender, uint256 amount, uint256 balance);
  event SubmitTransaction(
    address indexed owner,
    uint256 indexed txIndex,
    address indexed to,
    uint256 value,
    bytes data
  );
  event ComfirmTransaction(address indexed owner, uint256 indexed txIndex);
  event RevokeConfirmation(address indexed owner, uint256 indexed txIndex);
  event ExecuteTransaction(address indexed owner, uint256 indexed txIndex);

  struct Transaction {
    address to;
    uint256 value;
    bytes data;
    bool executed;
    uint256 numConfirmations;
  }

  Transaction[] public transactions;

  receive() external payable {
    emit Deposit(msg.sender, msg.value, address(this).balance);
  }

  function submitTransaction(address _to, uint256 _value, bytes memory _data) public {
    uint256 txIndex = transactions.length;

    transactions.push(Transaction({
      to: _to,
      value: _value,
      data: _data,
      executed: false,
      numConfirmations: 0
    }));

    emit SubmitTransaction(msg.sender, txIndex, _to, _value, _data);
  }

  function confirmTransaction(uint256 _txIndex) public {
      // ... confirmation logic ...
      emit ComfirmTransaction(msg.sender, _txIndex);
  }

    function executeTransaction(uint256 _txIndex) public {
      // ... execution logic ...
      emit ExecuteTransaction(msg.sender, _txIndex);
  }
}