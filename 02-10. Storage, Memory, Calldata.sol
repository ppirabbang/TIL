// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract StoragePointer {
  struct User {
    string name;
    uint256 balance;
    bool active;
  }

  mapping(address => User) public users;

  //storgae 포인터로 직접 수정
  function updateUser(address addr, uint256 newBalance) external {
    User storage user = users[addr]; // 포인터
    user.balance = newBalance;
    user.active = true;
  }

  //memory로 복사하면 원본 수정 안됨
  function wrongUpdate(address addr, uint256 newBalance) external view {
    User memory user = users[addr]; // 복사본
    user.balance = newBalance; // 복사본만 수정
  }
}

contract CalldataSlicing {
  function parseData(bytes calldata data) external pure returns (
    bytes4 selector,
    address target,
    uint256 value
  ) {
    // calldata 슬라이싱, 복사 없이 참조
    selector = bytes4(data[:4]);
    target = address(bytes20(data[4:24]));
    value = uint256(bytes32(data[24:56]));
  }
}

contract ArrayOptimization {
  uint256[] public data;

  // 비효율적 : storage 반복 접근
  function sumBad() external view returns (uint256 total) {
    for(uint256 i=0; i<data.length; i++) {
      total += data[i]; //매번 SLOAD
    }
  }

  // 효율적 : memory에 복사 후 처리
  function sumGood() external view returns (uint256 total) {
    uint256[] memory _data = data; // 한 번에 복사
    uint256 len = _data.length;
    for (uint256 i=0; i<len; i++) {
      total += _data[i]; // 메모리 접근
    }
  }
}

// 체크리스트
// □ 외부 함수 인자는 calldata 사용
// □ 반복문 내 storage 접근 최소화
// □ 큰 배열은 memory 복사 후 처리
// □ storage 포인터 초기화 확인
// □ memory 할당 크기 제한