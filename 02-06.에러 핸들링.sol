// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// require 기본 사용
// 특징 : 조건이 false면 revert, 남은 가스 환불, 변경 사항 롤백, 에러 메세지 포함 가능
contract RequireExample{
  mapping(address => uint256) public balances;
  function transfer(address to, uint256 amount) external {
    require(to != address(0), "zero address");
    require(amount > 0, "zero amount");
    require(balances[msg.sender] >= amount, "insufficient");

    balances[msg.sender] -= amount;
    balances[to] += amount;
  }
}

//revert
contract revertExample {
  mapping(address => uint256) public balances;

  function withdraw(uint256 amount) view external {
    if (amount == 0) {
      revert("zero amount");
    }
    if (balances[msg.sender] < amount) {
      revert("insufficient balance");
    }
  }
}

//require vs revert : if 조건이 복잡한 경우 revert 사용

//assert : 절대 발생해서는 안 되는 상황 체크, 내부 버그 감지용
contract assertExample {
  function divide(uint256 a, uint256 b) internal pure returns (uint256) {
    require(b != 0, "division by zero"); // 사용자 입력 검증

    uint256 result = a / b;

    assert(result * b <= a); // 수학적으로 항상 참, 불변성 체크

    return result;
  }
}

//Custom Error
// 장점 : 가스 절약, 구조화된 데이터, ABI에 포함되어 프론트에서 파싱 가능
// 정의, 컨트랙트 외부에 정의 가능
error Unauthorized();
error _InsufficientBalance(address account, uint256 required, uint256 available);
error InvalidInput(string reason);
error ZeroAddress();
error Expired(uint256 deadline, uint256 currentTime);

// 사용
contract Token {
  mapping(address => uint256) public balances;
  error InsufficientBalance(uint256 required, uint256 available);

  function transfer(address to, uint256 amount) external {
    if (to == address(0)) revert ZeroAddress();

    uint256 balance = balances[msg.sender];
    if (balance < amount) revert InsufficientBalance(amount, balance);
    
    balances[msg.sender] -= amount;
    balances[to] += amount;
  }
}

// 외부 호출 에러 처리
interface IExternalContract {
  function riskyOperation() external returns (uint256);
}

event CallFailed(string reason);
event PanicOccurred(uint256 errorCode);
event LowLevelError(bytes lovLevelData);

contract errorExample{
  function safeCall(address target) external returns (uint256 result, bool success) {
      try IExternalContract(target).riskyOperation() returns (uint256 value) {
      // 성공
      result = value;
      success = true;
    } catch Error(string memory reason) {
      emit CallFailed(reason);
      success = false;
    } catch Panic(uint256 errorCode) {
      emit PanicOccurred(errorCode);
      success = false;
    } catch (bytes memory lowLevelData) {
      emit LowLevelError(lowLevelData);
      success = false;
    }
  }

  // 컨트랙트 생성 에러
  // function deployContract(bytes memory bytecode) external returns (address) {
  //   try new ChildContract() returns (ChildContract child) {
  //     return address(child);
  //   } catch {
  //     revert DeploymentFailed();
  //   }
  // }
}

// Custom Error 파싱
// bytes4 selector로 에러 타입 확인
contract CustomExample{
  bytes4 constant INSUFFICIENT_BALANCE_SELECTOR = bytes4(keccak256("InsufficientBalance(uint256,uint256)"));

  function parseError(bytes memory errorData) internal pure returns (string memory) {
    if (errorData.length < 4) return "Unknown";

    bytes4 selector;
    assembly {
      selector := mload(add(errorData,32))
    }

    if (selector == INSUFFICIENT_BALANCE_SELECTOR) {
      // 파라미터 디코딩
      (uint256 required, uint256 available) = abi.decode(
        slice(errorData, 4, errorData.length - 4),
        (uint256, uint256)
      );
      return string(abi.encodePacked("Insufficient: need", required, " have ", available));
    }

    return "Unknown error";
  }
}

// 1. 명확한 에러 정의
// // 나쁜 예
// error Error1();
// error Error2();

// // 좋은 예
// error InsufficientBalance(uint256 required, uint256 available);
// error TransferToZeroAddress();
// error ApprovalToCurrentOwner();
// 2. 일관된 에러 네이밍
// // 컨벤션: [동사][명사] 또는 [형용사][명사]
// error InvalidAmount();
// error UnauthorizedCaller();
// error ExpiredDeadline();
// error ExceededMaxSupply();
// 3. 필요한 정보 포함
// // 디버깅에 도움되는 정보 포함
// error SlippageExceeded(
//     uint256 expectedAmount,
//     uint256 actualAmount,
//     uint256 slippageTolerance
// );
// 4. 입력 검증 순서
// function process(address to, uint256 amount, uint256 deadline) external {
//     // 1. 가장 기본적인 것부터 (가스 절약)
//     if (to == address(0)) revert ZeroAddress();
//     if (amount == 0) revert ZeroAmount();

//     // 2. 시간 관련
//     if (block.timestamp > deadline) revert Expired(deadline);

//     // 3. 권한 관련
//     if (!authorized[msg.sender]) revert Unauthorized();

//     // 4. 잔액 관련 (storage 읽기 필요)
//     if (balances[msg.sender] < amount) revert InsufficientBalance();

//     // 5. 실제 로직
//     // ...
// }